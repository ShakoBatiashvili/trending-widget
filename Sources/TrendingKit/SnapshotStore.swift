import Foundation

/// Keeps the last good snapshot per period on disk, so a widget can show old data when the network is down.
public struct SnapshotStore: Sendable {
    public let directory: URL

    public init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.directory = base.appendingPathComponent("TrendingWidget", isDirectory: true)
        }
    }

    private func fileURL(_ period: TrendingPeriod) -> URL {
        directory.appendingPathComponent("snapshot-\(period.rawValue).json")
    }

    public func load(_ period: TrendingPeriod) -> TrendingSnapshot? {
        guard let data = try? Data(contentsOf: fileURL(period)) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(TrendingSnapshot.self, from: data)
    }

    public func save(_ snapshot: TrendingSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: fileURL(snapshot.period), options: .atomic)
    }
}
