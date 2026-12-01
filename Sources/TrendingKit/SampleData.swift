import Foundation

public extension TrendingSnapshot {
    /// Believable placeholder content for the widget gallery and for previews.
    static let sample = TrendingSnapshot(
        period: .daily,
        repos: [
            TrendingRepo(owner: "swiftlang", name: "swift", summary: "The Swift Programming Language", language: "C++", languageColorHex: "#f34b7d", stars: 68_900, starsGained: 412),
            TrendingRepo(owner: "ollama", name: "ollama", summary: "Get up and running with large language models.", language: "Go", languageColorHex: "#00ADD8", stars: 152_000, starsGained: 380),
            TrendingRepo(owner: "astral-sh", name: "uv", summary: "An extremely fast Python package and project manager, written in Rust.", language: "Rust", languageColorHex: "#dea584", stars: 61_300, starsGained: 301),
            TrendingRepo(owner: "vercel", name: "next.js", summary: "The React Framework", language: "JavaScript", languageColorHex: "#f1e05a", stars: 131_000, starsGained: 244),
            TrendingRepo(owner: "microsoft", name: "vscode", summary: "Visual Studio Code", language: "TypeScript", languageColorHex: "#3178c6", stars: 175_000, starsGained: 198),
            TrendingRepo(owner: "denoland", name: "deno", summary: "A modern runtime for JavaScript and TypeScript.", language: "Rust", languageColorHex: "#dea584", stars: 100_000, starsGained: 160),
            TrendingRepo(owner: "home-assistant", name: "core", summary: "Open source home automation that puts local control and privacy first.", language: "Python", languageColorHex: "#3572A5", stars: 77_000, starsGained: 131),
            TrendingRepo(owner: "neovim", name: "neovim", summary: "Vim-fork focused on extensibility and usability", language: "Vim Script", languageColorHex: "#199f4b", stars: 83_000, starsGained: 120),
        ],
        fetchedAt: Date(timeIntervalSince1970: 1_790_000_000),
        source: .trendingPage
    )
}
