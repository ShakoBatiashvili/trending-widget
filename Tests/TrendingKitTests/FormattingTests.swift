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

    func testPeriodTitles() {
        XCTAssertEqual(TrendingPeriod.daily.title, "Today")
        XCTAssertEqual(TrendingPeriod.weekly.title, "This week")
    }
}
