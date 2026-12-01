import AppKit
import SwiftUI
import TrendingKit

// trendingctl: developer tool for the widget's data and looks.
//   trendingctl fetch [--period daily|weekly] [--limit N]    live network check, prints the list
//   trendingctl snapshot <dir> [--live] [--stale] [--empty]   renders the three widget sizes as PNGs
//   trendingctl window <dir> [--live] [--stale] [--empty]     renders the app window as PNGs

let args = Array(CommandLine.arguments.dropFirst())

func option(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), args.indices.contains(i + 1) else { return nil }
    return args[i + 1]
}

let period = TrendingPeriod(rawValue: option("--period") ?? "daily") ?? .daily

func fetchLive(limit: Int) async -> TrendingSnapshot? {
    do {
        return try await TrendingClient().fetch(period: period, limit: limit)
    } catch {
        FileHandle.standardError.write(Data("fetch failed: \(error.localizedDescription)\n".utf8))
        return nil
    }
}

@MainActor
func renderSnapshots(into dir: URL, snapshot: TrendingSnapshot?, stale: Bool) throws {
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let sizes: [(String, TrendingLayout, CGSize)] = [
        ("small", .small, CGSize(width: 158, height: 158)),
        ("medium", .medium, CGSize(width: 338, height: 158)),
        ("large", .large, CGSize(width: 338, height: 354)),
    ]
    for dark in [false, true] {
        for (name, layout, size) in sizes {
            let card = TrendingWidgetView(snapshot: snapshot, isStale: stale, layout: layout, links: false)
                .padding(16)
                .frame(width: size.width, height: size.height)
                .background(TrendingWidgetBackground())
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .environment(\.colorScheme, dark ? .dark : .light)
            let renderer = ImageRenderer(content: card)
            renderer.scale = 2
            guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
                  let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                throw NSError(domain: "trendingctl", code: 1, userInfo: [NSLocalizedDescriptionKey: "render failed: \(name)"])
            }
            let file = dir.appendingPathComponent("\(name)-\(dark ? "dark" : "light").png")
            try png.write(to: file)
            print("wrote \(file.path)")
        }
    }
}

@MainActor
func renderWindow(into dir: URL, snapshot: TrendingSnapshot?, stale: Bool) throws {
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    _ = NSApplication.shared
    let size = NSSize(width: 660, height: 860)
    for dark in [false, true] {
        var period = snapshot?.period ?? .daily
        let load: TrendingLoad? = snapshot.map { stale ? .cached($0, error: "offline") : .fresh($0) }
        let root = TrendingBrowserView(load: load, isLoading: false,
                                       period: Binding(get: { period }, set: { period = $0 }), onRefresh: {})
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.4))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
            throw NSError(domain: "trendingctl", code: 2, userInfo: [NSLocalizedDescriptionKey: "no bitmap"])
        }
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "trendingctl", code: 3, userInfo: [NSLocalizedDescriptionKey: "png failed"])
        }
        let file = dir.appendingPathComponent("window-\(dark ? "dark" : "light").png")
        try png.write(to: file)
        print("wrote \(file.path)")
    }
}

switch args.first {
case "window":
    guard args.count >= 2, !args[1].hasPrefix("--") else { print("usage: trendingctl window <dir> [--live] [--stale] [--empty]"); exit(2) }
    var snapshot: TrendingSnapshot? = TrendingSnapshot.sample
    if args.contains("--live") {
        guard let live = await fetchLive(limit: 25) else { exit(1) }
        snapshot = live
    }
    if args.contains("--empty") { snapshot = nil }
    do {
        let shown = snapshot
        try await MainActor.run { try renderWindow(into: URL(fileURLWithPath: args[1]), snapshot: shown, stale: args.contains("--stale")) }
    } catch {
        print("error: \(error)")
        exit(1)
    }
case "fetch":
    let limit = Int(option("--limit") ?? "") ?? 10
    guard let snapshot = await fetchLive(limit: limit) else { exit(1) }
    print("source: \(snapshot.source.rawValue)  period: \(snapshot.period.rawValue)  repos: \(snapshot.repos.count)")
    for (i, r) in snapshot.repos.enumerated() {
        let gain = r.starsGained.map(Formatting.gain) ?? "n/a"
        print(String(format: "%2d. %@  %@  ★%@  %@", i + 1, r.fullName, gain, Formatting.compact(r.stars), r.language ?? "-"))
    }
case "snapshot":
    guard args.count >= 2, !args[1].hasPrefix("--") else { print("usage: trendingctl snapshot <dir> [--live] [--stale] [--empty]"); exit(2) }
    let dir = URL(fileURLWithPath: args[1])
    var snapshot = TrendingSnapshot.sample
    if args.contains("--live") {
        guard let live = await fetchLive(limit: 25) else { exit(1) }
        snapshot = live
    }
    do {
        let shown: TrendingSnapshot? = args.contains("--empty") ? nil : snapshot
        try await MainActor.run { try renderSnapshots(into: dir, snapshot: shown, stale: args.contains("--stale")) }
    } catch {
        print("error: \(error)")
        exit(1)
    }
default:
    print("usage:\n  trendingctl fetch [--period daily|weekly] [--limit N]\n  trendingctl snapshot <dir> [--live] [--stale] [--empty]")
    exit(args.isEmpty ? 0 : 2)
}
