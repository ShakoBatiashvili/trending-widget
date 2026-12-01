import Foundation

/// How far back "trending" looks.
public enum TrendingPeriod: String, CaseIterable, Sendable, Codable {
    case daily
    case weekly

    public var title: String {
        switch self {
        case .daily: return "Today"
        case .weekly: return "This week"
        }
    }
}
