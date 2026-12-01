# Trending

A macOS desktop widget that shows what's trending on GitHub: public, open-source repositories, in the style of the Stocks watchlist widget.

<p>
  <img src="docs/images/widget-small.png" width="158" alt="Small widget">
  <img src="docs/images/widget-medium.png" width="338" alt="Medium widget">
</p>
<p><img src="docs/images/widget-large.png" width="338" alt="Large widget"></p>

Small shows the top 3 (the leader gets the stage), medium 5, large 8 with descriptions. Gold, silver and bronze badges mark the top three,
the green pill is stars gained in the period, and the thin bar compares each repo's gain with the biggest in the list.

Each row opens the repository in your browser (small: tap anywhere to open github.com/trending). Edit the widget (right-click it, Edit Widget) to choose **Today** or **This week**.

## Install

Needs macOS 14 or later, Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and an Apple Development
certificate (Xcode > Settings > Accounts > sign in with any Apple ID; the free tier is enough).

```sh
scripts/build-app.sh --install     # builds, copies to /Applications, opens the app once
```

Then right-click the desktop, choose **Edit Widgets**, search for **GitHub Trending** and add a size.

The signing team is read from your Apple Development certificate; set `TRENDING_TEAM_ID` to override it.

## The app window

Opening Trending.app shows the full list (about 15 repos) with a Today / This week toggle, three stat cards (top gainer, total stars
gained, top language), language filter chips, and the ranked list. It is the same data the widget shows.

<p><img src="docs/images/app-window.png" width="420" alt="App window"> <img src="docs/images/app-window-dark.png" width="420" alt="App window, dark"></p>

*Screenshots use live data from 2 December 2026. The look borrows from [app.aitmpl.com/trending](https://app.aitmpl.com/trending/): warm terracotta
accent, rank badges, growth pills, comparison bars and soft bordered cards.*

## Where the data comes from

GitHub has no official trending API. The widget reads the public `github.com/trending` page, which is unofficial and could change.
If the page can't be read it falls back to the GitHub search API (newest repositories ranked by stars) and labels the widget
"New & popular", because that API cannot say how many stars a repository gained. The last good result is cached, so an offline Mac
shows it marked "Offline". macOS decides how often a widget refreshes (the widget asks for every 30 minutes), so the list is
never live to the minute.

## Develop

```sh
swift test                                         # parser, client, cache, formatting (22 tests, real HTML fixtures)
swift run trendingctl fetch --period weekly        # live check: fetches and prints the list
swift run trendingctl snapshot /tmp/shots --live   # renders the three sizes (light and dark) to PNG
swift run trendingctl snapshot /tmp/shots --stale  # same, in the "Offline" state (--empty: "Can't reach GitHub")
swift run trendingctl window /tmp/shots --live     # renders the app window (light and dark)
```

Layout: `Sources/TrendingKit` (models, parser, client, cache, shared SwiftUI views), `Sources/trendingctl` (dev tool),
`Widget/` (WidgetKit extension), `App/` (host app), `project.yml` (XcodeGen), `docs/PLAN.md` (decisions).
The fixtures in `Tests/TrendingKitTests/Fixtures` are real trimmed pages. If the live `trendingctl fetch` returns zero repos or zero stars
while the tests pass, GitHub changed its markup: save a fresh page into the fixtures first, then fix `TrendingParser`.

## Troubleshooting

- **The widget isn't in the gallery:** open Trending.app once from `/Applications`. Check `pluginkit -mAvvv -i app.trendingwidget.app.widget`:
  it should list exactly one path, `/Applications/Trending.app/...`. Copies elsewhere (`dist/`, `build/`, DerivedData) can shadow it:
  `pluginkit -r <path to that .appex>`, then `killall chronod`.
- **Signing fails:** sign in to Xcode with your Apple ID, then rerun the script.
- **Widget shows "Can't reach GitHub":** the Mac is offline or GitHub is blocking the request; it retries every 10 minutes.
