import AppIntents
import TrendingKit
import WidgetKit

/// The one setting: how far back "trending" looks. Shown when you edit the widget.
enum PeriodOption: String, AppEnum {
    case daily
    case weekly

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Period"
    static let caseDisplayRepresentations: [PeriodOption: DisplayRepresentation] = [
        .daily: "Today",
        .weekly: "This week",
    ]

    var period: TrendingPeriod { self == .daily ? .daily : .weekly }
}

struct TrendingConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "GitHub Trending"
    static let description = IntentDescription("Choose how far back to look for trending repositories.")

    @Parameter(title: "Period", default: .daily)
    var period: PeriodOption
}
