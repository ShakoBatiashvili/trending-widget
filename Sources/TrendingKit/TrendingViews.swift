import SwiftUI

/// How much room the widget has. Maps one-to-one onto the WidgetKit families.
public enum TrendingLayout: Sendable {
    case small, medium, large

    public var rowCount: Int {
        switch self {
        case .small: return 3
        case .medium: return 5
        case .large: return 8
        }
    }
    /// WidgetKit only allows one tap target (`widgetURL`) in a small widget.
    public var linksRows: Bool { self != .small }
}

/// The widget's content, shared by the WidgetKit extension, the app and the snapshot tool.
/// It draws no background or padding: the widget container supplies both.
public struct TrendingWidgetView: View {
    let snapshot: TrendingSnapshot?
    let isStale: Bool
    let layout: TrendingLayout
    let links: Bool

    /// - Parameter links: make rows tappable (medium and large). Turn off only for `ImageRenderer`
    ///   snapshots, which cannot draw `Link`.
    public init(snapshot: TrendingSnapshot?, isStale: Bool = false, layout: TrendingLayout, links: Bool = true) {
        self.snapshot = snapshot
        self.isStale = isStale
        self.layout = layout
        self.links = links
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: layout == .small ? 6 : 8) {
            header
            if let snapshot, !snapshot.repos.isEmpty {
                rows(Array(snapshot.repos.prefix(layout.rowCount)))
            } else {
                emptyState
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Pieces

    private var header: some View {
        HStack(spacing: 5) {
            Image(systemName: "flame.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.orange)
            Text("Trending")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: 4)
            Text(subtitle)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private var subtitle: String {
        guard let snapshot else { return "" }
        if isStale {
            if layout == .small { return "Offline" } // no room for more
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return "Offline · " + formatter.localizedString(for: snapshot.fetchedAt, relativeTo: Date())
        }
        return snapshot.source == .searchAPI ? "New & popular" : snapshot.period.title
    }

    private func rows(_ repos: [TrendingRepo]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(repos.enumerated()), id: \.element.id) { index, repo in
                let isLast = index == repos.count - 1
                Group {
                    if layout.linksRows && links {
                        Link(destination: repo.url) { RepoRow(repo: repo, layout: layout) }
                    } else {
                        RepoRow(repo: repo, layout: layout)
                    }
                }
                .frame(maxHeight: .infinity)
                .overlay(alignment: .bottom) {
                    if !isLast && layout.linksRows { Divider().opacity(0.55) }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            Image(systemName: "wifi.slash")
                .font(.system(size: 18))
                .foregroundStyle(.secondary)
            Text("Can't reach GitHub")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.primary)
            Text("I'll try again soon.")
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

struct RepoRow: View {
    let repo: TrendingRepo
    let layout: TrendingLayout

    var body: some View {
        switch layout {
        case .small: small
        case .medium: medium
        case .large: large
        }
    }

    // Name over owner, gain on the right.
    private var small: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(repo.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(repo.owner)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 2)
            gain(compact: true)
        }
        .frame(maxHeight: .infinity)
    }

    // One line: dot, name, owner, gain and total on the right.
    private var medium: some View {
        HStack(spacing: 6) {
            LanguageDot(hex: repo.languageColorHex)
            HStack(spacing: 4) {
                Text(repo.name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .layoutPriority(1)
                Text(repo.owner)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            gain(compact: false)
            Text("★ " + Formatting.compact(repo.stars))
                .font(.system(size: 10.5).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 46, alignment: .trailing)
        }
        .frame(maxHeight: .infinity)
    }

    // Two lines: name and owner over a one-line description; gain over total on the right.
    private var large: some View {
        HStack(spacing: 8) {
            LanguageDot(hex: repo.languageColorHex)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(repo.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .layoutPriority(1)
                    Text(repo.owner)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text(repo.summary ?? repo.language ?? " ")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                gain(compact: false)
                Text("★ " + Formatting.compact(repo.stars))
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxHeight: .infinity)
    }

    /// "+1,258" in green when the source knows the gain, otherwise the star total.
    @ViewBuilder
    private func gain(compact: Bool) -> some View {
        if let gained = repo.starsGained {
            Text(compact ? "+" + Formatting.compact(gained) : Formatting.gain(gained))
                .font(.system(size: compact ? 11.5 : 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(.green)
                .lineLimit(1)
        } else {
            Text("★ " + Formatting.compact(repo.stars))
                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

struct LanguageDot: View {
    let hex: String?
    var body: some View {
        Circle()
            .fill(Color(hex: hex) ?? Color.secondary.opacity(0.35))
            .frame(width: 7, height: 7)
    }
}

extension Color {
    /// "#3572A5" or "#35A" (case-insensitive); anything else gives nil.
    init?(hex: String?) {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), s.hasPrefix("#") else { return nil }
        s.removeFirst()
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}
