import Foundation

/// Decodes GitHub's search API (`/search/repositories`), the fallback when the trending page cannot be read.
/// It cannot say how many stars were gained, only the total.
enum SearchFallback {
    private struct Response: Decodable {
        struct Item: Decodable {
            struct Owner: Decodable { let login: String }
            let name: String
            let owner: Owner
            let description: String?
            let language: String?
            let stargazersCount: Int
        }
        let items: [Item]
    }

    static func repos(from data: Data) throws -> [TrendingRepo] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Response.self, from: data).items.map {
            TrendingRepo(owner: $0.owner.login, name: $0.name, summary: $0.description, language: $0.language,
                         languageColorHex: nil, stars: $0.stargazersCount, starsGained: nil)
        }
    }

    /// Search window used to approximate "trending": recently created repositories, most starred first.
    static func createdSince(period: TrendingPeriod, now: Date) -> String {
        let days = period == .daily ? 7 : 30
        let date = now.addingTimeInterval(-Double(days) * 86_400)
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
