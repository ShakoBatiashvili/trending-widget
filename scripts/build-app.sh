#!/bin/zsh
# Builds dist/Trending.app, signed with your Apple Development certificate (macOS only loads a
# widget from a properly signed app).
#   scripts/build-app.sh             release build into dist/Trending.app
#   scripts/build-app.sh --install   also copy it to /Applications and open it once, so macOS registers the widget
# Signing team: set TRENDING_TEAM_ID, otherwise it is read from your "Apple Development" certificate.
set -euo pipefail
cd "$(dirname "$0")/.."

TEAM="${TRENDING_TEAM_ID:-$(security find-certificate -c "Apple Development" -p 2>/dev/null | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU=\([A-Z0-9]*\).*/\1/p')}"
if [ -z "$TEAM" ]; then
  echo "No Apple Development certificate found. Sign in to Xcode (Settings > Accounts) with your Apple ID, or set TRENDING_TEAM_ID." >&2
  exit 1
fi

if [ ! -f App/Resources/AppIcon.icns ]; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  swift scripts/make-icon.swift "$ICONSET"
  iconutil -c icns "$ICONSET" -o App/Resources/AppIcon.icns
fi

xcodegen generate --quiet
xcodebuild -project TrendingWidget.xcodeproj -scheme TrendingWidget -configuration Release \
  -derivedDataPath build -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" -quiet build

rm -rf dist/Trending.app
mkdir -p dist
cp -R build/Build/Products/Release/Trending.app dist/Trending.app
echo "Built dist/Trending.app"

if [ "${1:-}" = "--install" ]; then
  killall Trending 2>/dev/null || true
  rm -rf /Applications/Trending.app
  cp -R dist/Trending.app /Applications/Trending.app
  # Copies in dist/ and build/ would also register the widget; keep /Applications as the only one.
  for stale in dist/Trending.app build/Build/Products/Release/Trending.app; do
    pluginkit -r "$stale/Contents/PlugIns/TrendingWidgetExtension.appex" 2>/dev/null || true
  done
  open /Applications/Trending.app
  sleep 3
  echo "Registered widget extensions:"
  pluginkit -mAv -i app.trendingwidget.app.widget || true
fi
