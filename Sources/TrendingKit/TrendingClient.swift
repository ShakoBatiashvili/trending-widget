import Foundation

public enum TrendingError: Error, Equatable, LocalizedError {
    case badResponse(Int)
    case noRepositories

    public var errorDescription: String? {
        switch self {
        case .badResponse(let code): return "GitHub answered with HTTP \(code)."
        case .noRepositories: return "GitHub returned no repositories."
        }
    }
}

/// Downloads the trending list: the real trending page first, the search API if that fails.
public struct TrendingClient: Sendable {
    public var session: URLSession
    public var now: @Sendable () -> Date

    public init(session: URLSession = .shared, now: @escaping @Sendable () -> Date = { Date() }) {
        self.session = session
        self.now = now
    }

    public func fetch(period: TrendingPeriod, limit: Int = 25) async throws -> TrendingSnapshot {
        var pageError: Error?
        do {
            let repos = try await fetchTrendingPage(period: period)
            if !repos.isEmpty {
                return TrendingSnapshot(period: period, repos: Array(repos.prefix(limit)), fetchedAt: now(), source: .trendingPage)
            }
            pageError = TrendingError.noRepositories
        } catch {
            pageError = error
        }
        do {
            let repos = try await fetchSearch(period: period, limit: limit)
            guard !repos.isEmpty else { throw TrendingError.noRepositories }
            return TrendingSnapshot(period: period, repos: repos, fetchedAt: now(), source: .searchAPI)
        } catch {
            // Both sources failed: report the trending page's error, it is the primary source.
            throw pageError ?? error
        }
    }

    // MARK: Sources

    func fetchTrendingPage(period: TrendingPeriod) async throws -> [TrendingRepo] {
        var request = URLRequest(url: URL(string: "https://github.com/trending?since=\(period.rawValue)")!)
        request.timeoutInterval = 15
        request.setValue("text/html", forHTTPHeaderField: "Accept")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        let data = try await send(request)
        return TrendingParser.parse(html: String(decoding: data, as: UTF8.self))
    }

    func fetchSearch(period: TrendingPeriod, limit: Int) async throws -> [TrendingRepo] {
        let since = SearchFallback.createdSince(period: period, now: now())
        var comps = URLComponents(string: "https://api.github.com/search/repositories")!
        comps.queryItems = [
            URLQueryItem(name: "q", value: "created:>\(since)"),
            URLQueryItem(name: "sort", value: "stars"),
            URLQueryItem(name: "order", value: "desc"),
            URLQueryItem(name: "per_page", value: String(limit)),
        ]
        var request = URLRequest(url: comps.url!)
        request.timeoutInterval = 15
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        return try SearchFallback.repos(from: try await send(request))
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw TrendingError.badResponse(http.statusCode)
        }
        return data
    }

    static let userAgent = "TrendingWidget/1.0 (macOS)"
}
