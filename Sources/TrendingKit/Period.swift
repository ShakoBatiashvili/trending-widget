import Foundation

/// How far back "trending" looks.
public enum TrendingPeriod: String, CaseIterable, Sendable, Codable {
    case daily
    case weekly

    /// Short form for tight spaces such as the small widget's header.
    public var shortTitle: String {
        switch self {
        case .daily: return "Today"
        case .weekly: return "Week"
        }
    }

    public var title: String {
        switch self {
        case .daily: return "Today"
        case .weekly: return "This week"
        }
    }
}
