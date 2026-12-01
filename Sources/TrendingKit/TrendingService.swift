import Foundation

/// What a refresh produced, so the UI can say whether it is showing live or remembered data.
public enum TrendingLoad: Sendable {
    case fresh(TrendingSnapshot)
    /// The network failed; this is the last good snapshot.
    case cached(TrendingSnapshot, error: String)
    case failed(error: String)

    public var snapshot: TrendingSnapshot? {
        switch self {
        case .fresh(let s), .cached(let s, _): return s
        case .failed: return nil
        }
    }
    public var isStale: Bool {
        if case .cached = self { return true }
        return false
    }
    public var isFailure: Bool {
        if case .failed = self { return true }
        return false
    }
}

/// Fetch, remember, and fall back to the remembered copy. Shared by the app and the widget.
public struct TrendingService: Sendable {
    public var client: TrendingClient
    public var store: SnapshotStore

    public init(client: TrendingClient = TrendingClient(), store: SnapshotStore = SnapshotStore()) {
        self.client = client
        self.store = store
    }

    public func refresh(period: TrendingPeriod, limit: Int = 25) async -> TrendingLoad {
        do {
            let snapshot = try await client.fetch(period: period, limit: limit)
            store.save(snapshot)
            return .fresh(snapshot)
        } catch {
            let message = error.localizedDescription
            if let cached = store.load(period) { return .cached(cached, error: message) }
            return .failed(error: message)
        }
    }

    /// The remembered snapshot, without touching the network.
    public func cached(period: TrendingPeriod) -> TrendingSnapshot? { store.load(period) }
}
