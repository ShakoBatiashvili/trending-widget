import XCTest
@testable import TrendingKit

final class ServiceTests: XCTestCase {
    private var dir: URL!

    override func setUp() {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("trending-tests-\(UUID().uuidString)")
        StubProtocol.seen = []
        StubProtocol.handler = nil
    }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func service() -> TrendingService {
        TrendingService(client: TrendingClient(session: StubProtocol.session()), store: SnapshotStore(directory: dir))
    }

    func testStoreRoundTrip() {
        let store = SnapshotStore(directory: dir)
        XCTAssertNil(store.load(.daily))
        store.save(.sample)
        XCTAssertEqual(store.load(.daily), .sample)
        XCTAssertNil(store.load(.weekly)) // separate file per period
    }

    func testFreshLoadIsRemembered() async {
        StubProtocol.handler = { _ in (200, Fixture.data("trending-daily.html")) }
        let load = await service().refresh(period: .daily)
        guard case .fresh(let snapshot) = load else { return XCTFail("\(load)") }
        XCTAssertEqual(snapshot.repos.count, 5)
        XCTAssertEqual(SnapshotStore(directory: dir).load(.daily)?.repos.count, 5)
    }

    func testOfflineShowsTheRememberedCopy() async {
        StubProtocol.handler = { _ in (200, Fixture.data("trending-daily.html")) }
        _ = await service().refresh(period: .daily)

        StubProtocol.handler = { _ in (503, Data()) }
        let load = await service().refresh(period: .daily)
        guard case .cached(let snapshot, let error) = load else { return XCTFail("\(load)") }
        XCTAssertEqual(snapshot.repos.count, 5)
        XCTAssertTrue(load.isStale)
        XCTAssertFalse(error.isEmpty)
    }

    func testOfflineWithNothingRememberedFails() async {
        StubProtocol.handler = { _ in (503, Data()) }
        let load = await service().refresh(period: .weekly)
        XCTAssertTrue(load.isFailure)
        XCTAssertNil(load.snapshot)
    }
}
