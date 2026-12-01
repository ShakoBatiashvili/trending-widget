import Foundation

/// One repository in the trending list.
public struct TrendingRepo: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let owner: String
    public let name: String
    public let summary: String?
    public let language: String?
    /// Hex color such as `#3572A5`, as GitHub shows next to the language.
    public let languageColorHex: String?
    public let stars: Int
    /// Stars gained in the period. `nil` when the data source cannot say (search fallback).
    public let starsGained: Int?

    public var id: String { fullName }
    public var fullName: String { "\(owner)/\(name)" }
    public var url: URL {
        URL(string: "https://github.com/\(owner)/\(name)") ?? URL(string: "https://github.com")!
    }

    public init(owner: String, name: String, summary: String? = nil, language: String? = nil,
                languageColorHex: String? = nil, stars: Int, starsGained: Int? = nil) {
        self.owner = owner
        self.name = name
        self.summary = summary
        self.language = language
        self.languageColorHex = languageColorHex
        self.stars = stars
        self.starsGained = starsGained
    }
}

/// Where a snapshot's data came from.
public enum TrendingSource: String, Codable, Sendable {
    /// github.com/trending (GitHub's real "Trending" list).
    case trendingPage
    /// The GitHub search API: newest repositories ranked by stars. Used only if the trending page fails.
    case searchAPI
}

public struct TrendingSnapshot: Codable, Equatable, Sendable {
    public let period: TrendingPeriod
    public let repos: [TrendingRepo]
    public let fetchedAt: Date
    public let source: TrendingSource

    public init(period: TrendingPeriod, repos: [TrendingRepo], fetchedAt: Date, source: TrendingSource) {
        self.period = period
        self.repos = repos
        self.fetchedAt = fetchedAt
        self.source = source
    }
}
