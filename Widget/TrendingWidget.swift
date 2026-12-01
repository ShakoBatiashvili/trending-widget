import SwiftUI
import TrendingKit
import WidgetKit

struct TrendingEntry: TimelineEntry {
    let date: Date
    let snapshot: TrendingSnapshot?
    /// True when GitHub could not be reached and `snapshot` is the last remembered copy.
    let isStale: Bool
    let period: TrendingPeriod

    static let sample = TrendingEntry(date: .now, snapshot: .sample, isStale: false, period: .daily)
}

struct TrendingProvider: AppIntentTimelineProvider {
    typealias Entry = TrendingEntry
    typealias Intent = TrendingConfigurationIntent

    private let service = TrendingService()

    /// Redacted look shown while the widget loads and in the gallery.
    func placeholder(in context: Context) -> TrendingEntry { .sample }

    func snapshot(for configuration: TrendingConfigurationIntent, in context: Context) async -> TrendingEntry {
        if context.isPreview { return .sample } // the widget gallery
        let period = configuration.period.period
        if let cached = service.cached(period: period) {
            return TrendingEntry(date: .now, snapshot: cached, isStale: false, period: period)
        }
        return entry(for: await service.refresh(period: period), period: period)
    }

    func timeline(for configuration: TrendingConfigurationIntent, in context: Context) async -> Timeline<TrendingEntry> {
        let period = configuration.period.period
        let load = await service.refresh(period: period)
        // macOS decides the real refresh time; this is only a request. Ask sooner after a failure.
        let wait: TimeInterval = (load.isFailure || load.isStale) ? 10 * 60 : 30 * 60
        return Timeline(entries: [entry(for: load, period: period)], policy: .after(Date().addingTimeInterval(wait)))
    }

    private func entry(for load: TrendingLoad, period: TrendingPeriod) -> TrendingEntry {
        TrendingEntry(date: .now, snapshot: load.snapshot, isStale: load.isStale, period: period)
    }
}

struct TrendingEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TrendingEntry

    private var layout: TrendingLayout {
        switch family {
        case .systemSmall: return .small
        case .systemLarge: return .large
        default: return .medium
        }
    }

    var body: some View {
        TrendingWidgetView(snapshot: entry.snapshot, isStale: entry.isStale, layout: layout)
            // Tapping anywhere that is not a repo opens GitHub's own trending page.
            .widgetURL(URL(string: "https://github.com/trending?since=\(entry.period.rawValue)"))
            .containerBackground(for: .widget) { TrendingWidgetBackground() }
    }
}

struct GitHubTrendingWidget: Widget {
    let kind = "GitHubTrending"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TrendingConfigurationIntent.self, provider: TrendingProvider()) { entry in
            TrendingEntryView(entry: entry)
        }
        .configurationDisplayName("GitHub Trending")
        .description("What's trending on GitHub, at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
