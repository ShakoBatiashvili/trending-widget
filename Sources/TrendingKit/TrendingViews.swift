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

/// The widget's content, shared by the WidgetKit extension and the snapshot tool.
/// It draws no background or padding: the widget container supplies both.
public struct TrendingWidgetView: View {
    let snapshot: TrendingSnapshot?
    let isStale: Bool
    let layout: TrendingLayout
    let links: Bool
    @Environment(\.colorScheme) private var scheme

    /// - Parameter links: make rows tappable (medium and large). Turn off only for `ImageRenderer`
    ///   snapshots, which cannot draw `Link`.
    public init(snapshot: TrendingSnapshot?, isStale: Bool = false, layout: TrendingLayout, links: Bool = true) {
        self.snapshot = snapshot
        self.isStale = isStale
        self.layout = layout
        self.links = links
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: layout == .small ? 7 : 9) {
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
        HStack(spacing: 6) {
            BrandTile(size: layout == .small ? 17 : 20)
            Text("Trending")
                .font(.system(size: layout == .small ? 12.5 : 14, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: 4)
            if snapshot != nil {
                if layout == .small {
                    // No room for a capsule next to the title.
                    Text(chipText)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(isStale ? Color.secondary : TrendingTheme.accentText(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    PeriodChip(text: chipText, offline: isStale)
                }
            }
        }
    }

    private var chipText: String {
        guard let snapshot else { return "" }
        if isStale {
            if layout == .small { return "Offline" } // no room for more
            return "Offline · " + Formatting.relative(snapshot.fetchedAt, abbreviated: true)
        }
        if snapshot.source == .searchAPI { return layout == .small ? "New" : "New & popular" }
        return layout == .small ? snapshot.period.shortTitle : snapshot.period.title
    }

    private func rows(_ repos: [TrendingRepo]) -> some View {
        let maxGain = Double(repos.compactMap(\.starsGained).max() ?? 0)
        return VStack(spacing: layout == .large ? 3 : 0) {
            ForEach(Array(repos.enumerated()), id: \.element.id) { index, repo in
                let fraction: Double? = maxGain > 0 ? repo.starsGained.map { Double($0) / maxGain } : nil
                let hero = layout == .small && index == 0
                let row = RepoRow(repo: repo, rank: index + 1, layout: layout, fraction: fraction)
                Group {
                    if layout.linksRows && links {
                        Link(destination: repo.url) { row }
                    } else {
                        row
                    }
                }
                .frame(maxHeight: hero ? nil : CGFloat.infinity)
                .overlay(alignment: .bottom) {
                    if layout == .medium && index < repos.count - 1 { Divider().opacity(0.45) }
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
    let rank: Int
    let layout: TrendingLayout
    let fraction: Double?

    var body: some View {
        switch layout {
        case .small: if rank == 1 { hero } else { compact }
        case .medium: medium
        case .large: large
        }
    }

    // Small widget: #1 gets the stage, with a bar showing how far ahead it is.
    private var hero: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                RankBadge(rank: rank, size: 19)
                Text(repo.name)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            HStack(spacing: 6) {
                Text(repo.owner)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 2)
                gain(compact: true, size: 10)
            }
            if let fraction { GainBar(fraction: fraction) }
        }
        .padding(.bottom, 2)
    }

    // Small widget, rows 2 and 3.
    private var compact: some View {
        HStack(spacing: 6) {
            RankBadge(rank: rank, size: 15)
            Text(repo.name)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 2)
            gain(compact: true, size: 11, pill: false)
        }
        .frame(maxHeight: .infinity)
    }

    // One line: badge, name and owner, gain pill and total stars.
    private var medium: some View {
        HStack(spacing: 7) {
            RankBadge(rank: rank, size: 17)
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
            gain(compact: false, size: 10.5)
            Text("★ " + Formatting.compact(repo.stars))
                .font(.system(size: 10.5).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, alignment: .trailing)
        }
        .frame(maxHeight: .infinity)
    }

    // Name and owner, a line with language and description, then a gain bar; pill and total on the right.
    private var large: some View {
        HStack(alignment: .center, spacing: 9) {
            RankBadge(rank: rank, size: 21)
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
                HStack(spacing: 4) {
                    if repo.languageColorHex != nil { LanguageDot(hex: repo.languageColorHex, size: 6) }
                    Text(repo.summary ?? repo.language ?? " ")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if let fraction { GainBar(fraction: fraction, height: 2.5) }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 3) {
                gain(compact: false, size: 11)
                Text("★ " + Formatting.compact(repo.stars))
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxHeight: .infinity)
    }

    /// "+1,258" in a green pill when the source knows the gain, otherwise the star total.
    @ViewBuilder
    private func gain(compact: Bool, size: CGFloat, pill: Bool = true) -> some View {
        if let gained = repo.starsGained {
            let text = compact ? "+" + Formatting.compact(gained) : Formatting.gain(gained)
            if pill { GainPill(text: text, size: size) } else { GainText(text: text, size: size) }
        } else {
            Text("★ " + Formatting.compact(repo.stars))
                .font(.system(size: size + 0.5, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
