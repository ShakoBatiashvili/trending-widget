import XCTest
@testable import TrendingKit

/// Stands in for the network: every request goes to `handler`.
final class StubProtocol: URLProtocol {
    typealias Reply = (status: Int, body: Data)
    nonisolated(unsafe) static var handler: ((URLRequest) -> Reply)?
    nonisolated(unsafe) static var seen: [URLRequest] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.seen.append(request)
        let reply: Reply = Self.handler?(request) ?? (status: 500, body: Data())
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}

    static func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubProtocol.self]
        return URLSession(configuration: config)
    }
}

final class ClientTests: XCTestCase {
    private let fixedNow = Date(timeIntervalSince1970: 1_790_000_000) // 2026-09-21 UTC

    override func setUp() {
        StubProtocol.seen = []
        StubProtocol.handler = nil
    }

    private func client() -> TrendingClient {
        TrendingClient(session: StubProtocol.session(), now: { self.fixedNow })
    }

    func testReadsTheTrendingPage() async throws {
        StubProtocol.handler = { _ in (200, Fixture.data("trending-weekly.html")) }
        let snapshot = try await client().fetch(period: .weekly, limit: 3)
        XCTAssertEqual(snapshot.source, .trendingPage)
        XCTAssertEqual(snapshot.period, .weekly)
        XCTAssertEqual(snapshot.repos.count, 3) // limit applied
        XCTAssertEqual(snapshot.fetchedAt, fixedNow)

        XCTAssertEqual(StubProtocol.seen.count, 1)
        let request = StubProtocol.seen[0]
        XCTAssertEqual(request.url?.absoluteString, "https://github.com/trending?since=weekly")
        XCTAssertEqual(request.value(forHTTPHeaderField: "User-Agent"), TrendingClient.userAgent)
    }

    func testFallsBackToSearchWhenThePageFails() async throws {
        StubProtocol.handler = { request in
            request.url?.host == "github.com" ? (503, Data()) : (200, Fixture.data("search-results.json"))
        }
        let snapshot = try await client().fetch(period: .daily)
        XCTAssertEqual(snapshot.source, .searchAPI)
        XCTAssertEqual(snapshot.repos.count, 4)
        XCTAssertTrue(snapshot.repos.allSatisfy { $0.starsGained == nil })

        let items = URLComponents(url: StubProtocol.seen.last!.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        XCTAssertEqual(value("q"), "created:>2026-09-14")
        XCTAssertEqual(value("sort"), "stars")
        XCTAssertEqual(value("order"), "desc")
    }

    func testFallsBackWhenThePageHasNoRows() async throws {
        StubProtocol.handler = { request in
            request.url?.host == "github.com" ? (200, Data("<html>login wall</html>".utf8)) : (200, Fixture.data("search-results.json"))
        }
        let snapshot = try await client().fetch(period: .daily)
        XCTAssertEqual(snapshot.source, .searchAPI)
    }

    func testThrowsWhenEverythingFails() async {
        StubProtocol.handler = { _ in (503, Data()) }
        do {
            _ = try await client().fetch(period: .daily)
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? TrendingError, .badResponse(503))
        }
    }
}

final class SearchFallbackTests: XCTestCase {
    func testDecodesRealSearchResponse() throws {
        let repos = try SearchFallback.repos(from: Fixture.data("search-results.json"))
        XCTAssertEqual(repos.count, 4)
        XCTAssertTrue(repos.allSatisfy { !$0.owner.isEmpty && !$0.name.isEmpty && $0.stars > 0 })
        XCTAssertEqual(repos.map(\.stars), repos.map(\.stars).sorted(by: >)) // API returns most-starred first
    }

    func testSearchWindow() {
        let now = Date(timeIntervalSince1970: 1_790_000_000)
        XCTAssertEqual(SearchFallback.createdSince(period: .daily, now: now), "2026-09-14")
        XCTAssertEqual(SearchFallback.createdSince(period: .weekly, now: now), "2026-08-22")
    }
}
