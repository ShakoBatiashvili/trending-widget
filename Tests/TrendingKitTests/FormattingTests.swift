import XCTest
@testable import TrendingKit

final class FormattingTests: XCTestCase {
    func testCompact() {
        XCTAssertEqual(Formatting.compact(0), "0")
        XCTAssertEqual(Formatting.compact(999), "999")
        XCTAssertEqual(Formatting.compact(1_000), "1k")
        XCTAssertEqual(Formatting.compact(1_250), "1.3k")
        XCTAssertEqual(Formatting.compact(31_570), "31.6k")
        XCTAssertEqual(Formatting.compact(694_000), "694k")
        XCTAssertEqual(Formatting.compact(1_300_000), "1.3M")
        XCTAssertEqual(Formatting.compact(2_000_000), "2M")
    }

    func testGain() {
        XCTAssertEqual(Formatting.gain(12), "+12")
        XCTAssertEqual(Formatting.gain(1_258), "+1,258")
    }

    func testRelative() {
        let now = Date(timeIntervalSince1970: 1_790_000_000)
        XCTAssertEqual(Formatting.relative(now.addingTimeInterval(-5), now: now), "just now")
        XCTAssertEqual(Formatting.relative(now.addingTimeInterval(-7_200), now: now), "2 hours ago")
        XCTAssertTrue(Formatting.relative(now.addingTimeInterval(-7_200), now: now, abbreviated: true).contains("2"))
    }

    func testLanguageSummary() {
        let repos = [
            TrendingRepo(owner: "a", name: "1", language: "Rust", languageColorHex: "#dea584", stars: 1),
            TrendingRepo(owner: "a", name: "2", language: "Go", languageColorHex: "#00ADD8", stars: 1),
            TrendingRepo(owner: "a", name: "3", language: "Rust", stars: 1),
            TrendingRepo(owner: "a", name: "4", stars: 1),
        ]
        let summary = TrendingBrowserView.languages(in: repos)
        XCTAssertEqual(summary.map(\.name), ["Rust", "Go"])      // most repos first, repos without a language skipped
        XCTAssertEqual(summary.map(\.count), [2, 1])
        XCTAssertEqual(summary[0].hex, "#dea584")
    }

    func testPeriodTitles() {
        XCTAssertEqual(TrendingPeriod.daily.title, "Today")
        XCTAssertEqual(TrendingPeriod.weekly.title, "This week")
    }
}
