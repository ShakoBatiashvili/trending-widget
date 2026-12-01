import AppKit
import SwiftUI

/// The app window: a header, three stat cards, language chips and the ranked list.
/// Pure view: all state comes in as values, so the app, previews and the snapshot tool share it.
public struct TrendingBrowserView: View {
    let load: TrendingLoad?
    let isLoading: Bool
    @Binding var period: TrendingPeriod
    let onRefresh: () -> Void

    @State private var language: String?
    @Environment(\.colorScheme) private var scheme

    public init(load: TrendingLoad?, isLoading: Bool, period: Binding<TrendingPeriod>, onRefresh: @escaping () -> Void) {
        self.load = load
        self.isLoading = isLoading
        self._period = period
        self.onRefresh = onRefresh
    }

    public var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    content
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 22)
            }
            Divider()
            footer
        }
        .background(TrendingWidgetBackground())
        .frame(minWidth: 580, minHeight: 560)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            BrandTile(size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text("GitHub Trending")
                    .font(.system(size: 22, weight: .bold))
                Text("What developers are starring right now")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            PeriodSegmented(period: $period)
            Button(action: onRefresh) {
                Group {
                    if isLoading { ProgressView().controlSize(.small) } else { Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .semibold)) }
                }
                .frame(width: 32, height: 30)
                .trendingCard(cornerRadius: 8)
            }
            .buttonStyle(.plain)
            .help("Refresh (⌘R)")
            .keyboardShortcut("r")
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if let snapshot = load?.snapshot {
            let languages = Self.languages(in: snapshot.repos)
            let active = languages.contains { $0.name == language } ? language : nil
            let shown = snapshot.repos.enumerated().filter { active == nil || $0.element.language == active }
            statCards(snapshot)
            chips(languages, total: snapshot.repos.count, active: active)
            list(snapshot, shown: shown.map { ($0.offset + 1, $0.element) })
        } else if load?.isFailure == true {
            VStack(spacing: 8) {
                Image(systemName: "wifi.slash").font(.system(size: 30)).foregroundStyle(.secondary)
                Text("Can't reach GitHub").font(.headline)
                Text("Check your connection and press Refresh. The widget keeps trying on its own.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 280)
        } else {
            ProgressView("Loading trending repositories...")
                .frame(maxWidth: .infinity, minHeight: 280)
        }
    }

    private func statCards(_ snapshot: TrendingSnapshot) -> some View {
        let repos = snapshot.repos
        let hasGains = repos.contains { $0.starsGained != nil }
        let top: TrendingRepo?
        if hasGains {
            top = repos.max { ($0.starsGained ?? 0) < ($1.starsGained ?? 0) }
        } else {
            top = repos.max { $0.stars < $1.stars }
        }
        let topLanguage = Self.languages(in: repos).first
        return HStack(spacing: 12) {
            if hasGains {
                StatCard(title: "Top gainer", value: Formatting.gain(top?.starsGained ?? 0), caption: top?.name ?? "", tint: true)
                StatCard(title: "Stars gained", value: Formatting.gain(repos.compactMap(\.starsGained).reduce(0, +)),
                         caption: "across \(repos.count) repos")
            } else {
                StatCard(title: "Most starred", value: Formatting.compact(top?.stars ?? 0), caption: top?.name ?? "", tint: true)
                StatCard(title: "Total stars", value: Formatting.compact(repos.map(\.stars).reduce(0, +)),
                         caption: "across \(repos.count) repos")
            }
            StatCard(title: "Top language", value: topLanguage?.name ?? "-",
                     caption: topLanguage.map { "\($0.count) of \(repos.count) repos" } ?? "")
        }
    }

    private func chips(_ languages: [(name: String, count: Int, hex: String?)], total: Int, active: String?) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(label: "All", count: total, dotHex: nil, selected: active == nil) { language = nil }
                ForEach(languages.prefix(7), id: \.name) { item in
                    FilterChip(label: item.name, count: item.count, dotHex: item.hex, selected: active == item.name) {
                        language = (active == item.name) ? nil : item.name
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func list(_ snapshot: TrendingSnapshot, shown: [(Int, TrendingRepo)]) -> some View {
        let maxGain = Double(snapshot.repos.compactMap(\.starsGained).max() ?? 0)
        let caption: String = snapshot.repos.contains { $0.starsGained != nil }
            ? (snapshot.period == .daily ? "Stars gained today" : "Stars gained this week") : "Total stars"
        return VStack(spacing: 0) {
            HStack {
                Text("TRENDING \(snapshot.period.title.uppercased())")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.7)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(caption).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            ForEach(shown, id: \.1.id) { rank, repo in
                Divider().opacity(0.6)
                BrowserRow(rank: rank, repo: repo, fraction: maxGain > 0 ? repo.starsGained.map { Double($0) / maxGain } : nil)
            }
            if shown.isEmpty {
                Text("No repositories in this language right now.")
                    .font(.system(size: 12)).foregroundStyle(.secondary).padding(24)
            }
        }
        .trendingCard()
    }

    // MARK: Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(status).font(.system(size: 11)).foregroundStyle(.secondary)
            Label("Add the widget: right-click the desktop, choose Edit Widgets, search for GitHub Trending.", systemImage: "square.grid.2x2")
                .font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.vertical, 9)
    }

    private var status: String {
        guard let load, let snapshot = load.snapshot else { return " " }
        let ago = Formatting.relative(snapshot.fetchedAt)
        var text = load.isStale ? "Offline, showing saved data from \(ago)." : "Updated \(ago)."
        if snapshot.source == .searchAPI {
            text += " GitHub's trending page was unavailable, so this is new repositories ranked by stars."
        }
        return text
    }

    static func languages(in repos: [TrendingRepo]) -> [(name: String, count: Int, hex: String?)] {
        var counts: [String: (count: Int, hex: String?)] = [:]
        for repo in repos {
            guard let name = repo.language else { continue }
            counts[name] = (((counts[name]?.count) ?? 0) + 1, counts[name]?.hex ?? repo.languageColorHex)
        }
        return counts.map { (name: $0.key, count: $0.value.count, hex: $0.value.hex) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.name < $1.name }
    }
}

// MARK: - Pieces

private struct StatCard: View {
    let title: String
    let value: String
    let caption: String
    var tint = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 24, weight: .bold).monospacedDigit())
                .foregroundStyle(tint ? TrendingTheme.positive(scheme) : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .trendingCard()
    }
}

private struct FilterChip: View {
    let label: String
    let count: Int
    let dotHex: String?
    let selected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let dotHex { LanguageDot(hex: dotHex, size: 7) }
                Text(label).font(.system(size: 12, weight: .medium))
                Text("\(count)")
                    .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(selected ? Color.white.opacity(0.85) : Color.secondary)
            }
            .foregroundStyle(selected ? Color.white : Color.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(selected ? TrendingTheme.accent : Color.primary.opacity(scheme == .dark ? 0.06 : 0.03)))
            .overlay(Capsule().strokeBorder(selected ? Color.clear : Color.primary.opacity(0.10), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct PeriodSegmented: View {
    @Binding var period: TrendingPeriod
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 2) {
            ForEach(TrendingPeriod.allCases, id: \.self) { item in
                let selected = item == period
                Button { period = item } label: {
                    Text(item.title)
                        .font(.system(size: 12, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Color.primary : Color.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(scheme == .dark ? Color.white.opacity(0.14) : Color.white)
                                    .shadow(color: .black.opacity(0.10), radius: 1.5, y: 0.5)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(scheme == .dark ? 0.07 : 0.05)))
    }
}

private struct BrowserRow: View {
    let rank: Int
    let repo: TrendingRepo
    let fraction: Double?
    @State private var hovering = false

    var body: some View {
        Button { NSWorkspace.shared.open(repo.url) } label: {
            HStack(alignment: .top, spacing: 12) {
                RankBadge(rank: rank, size: 26)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(repo.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(.primary)
                        Text(repo.owner).font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    if let summary = repo.summary {
                        Text(summary)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    if let language = repo.language {
                        HStack(spacing: 5) {
                            LanguageDot(hex: repo.languageColorHex, size: 8)
                            Text(language).font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                    }
                    if let fraction { GainBar(fraction: fraction).padding(.top, 2) }
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 6) {
                    if let gained = repo.starsGained { GainPill(text: Formatting.gain(gained), size: 12) }
                    Text("★ " + Formatting.compact(repo.stars))
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(hovering ? 0.04 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("Open on GitHub") { NSWorkspace.shared.open(repo.url) }
            Button("Copy Link") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(repo.url.absoluteString, forType: .string)
            }
        }
    }
}
