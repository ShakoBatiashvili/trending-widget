import XCTest
@testable import TrendingKit

final class ParserTests: XCTestCase {
    func testDailyFixtureParsesFiveRepos() {
        let repos = TrendingParser.parse(html: Fixture.text("trending-daily.html"))
        XCTAssertEqual(repos.count, 5)

        let first = repos[0]
        XCTAssertEqual(first.owner, "elementalsouls")
        XCTAssertEqual(first.name, "Claude-BugHunter")
        XCTAssertEqual(first.fullName, "elementalsouls/Claude-BugHunter")
        XCTAssertEqual(first.url.absoluteString, "https://github.com/elementalsouls/Claude-BugHunter")
        XCTAssertTrue(first.summary?.hasPrefix("A Claude Code skill bundle for bug hunting") == true)
        XCTAssertEqual(first.language, "Python")
        XCTAssertEqual(first.languageColorHex, "#3572A5")
        XCTAssertEqual(first.stars, 31_570)
        XCTAssertEqual(first.starsGained, 1_590)

        XCTAssertEqual(repos[1].fullName, "obra/superpowers")
        XCTAssertEqual(repos[1].stars, 330_497)
        XCTAssertEqual(repos[1].starsGained, 1_020)
        XCTAssertEqual(repos[1].language, "Shell")
    }

    func testWeeklyFixtureReadsStarsThisWeek() {
        let repos = TrendingParser.parse(html: Fixture.text("trending-weekly.html"))
        XCTAssertEqual(repos.count, 5)
        XCTAssertEqual(repos[0].fullName, "backnotprop/plannotator")
        XCTAssertEqual(repos[0].starsGained, 1_258)
        XCTAssertEqual(repos[0].stars, 16_046)
        XCTAssertEqual(repos[0].language, "TypeScript")
    }

    func testInlineLinksInDescriptionBecomePlainText() {
        let repos = TrendingParser.parse(html: Fixture.text("trending-daily.html"))
        let summary = repos[2].summary ?? ""
        XCTAssertTrue(summary.contains("https://clianything.cc/"), summary)
        XCTAssertFalse(summary.contains("<"), summary)
    }

    func testEdgeCases() {
        let repos = TrendingParser.parse(html: Fixture.text("trending-edge.html"))
        // The malformed row and the non-"Box-row" article are skipped.
        XCTAssertEqual(repos.map(\.fullName), ["acme/no-language", "a-b/c.d_e"])

        let bare = repos[0]
        XCTAssertNil(bare.summary)
        XCTAssertNil(bare.language)
        XCTAssertNil(bare.languageColorHex)
        XCTAssertEqual(bare.stars, 1_234_567)
        XCTAssertEqual(bare.starsGained, 12) // "this month"

        let rich = repos[1]
        XCTAssertEqual(rich.owner, "a-b")
        XCTAssertEqual(rich.name, "c.d_e")
        XCTAssertEqual(rich.summary, "Fast & small: a <tool> for \"things\" 'n' stuff with a link and odd spacing here")
        XCTAssertEqual(rich.language, "Rust")
        XCTAssertEqual(rich.languageColorHex, "#dea584")
        XCTAssertEqual(rich.stars, 999)
        XCTAssertEqual(rich.starsGained, 1_258)
    }

    func testUnreadablePagesYieldNoRepos() {
        XCTAssertEqual(TrendingParser.parse(html: ""), [])
        XCTAssertEqual(TrendingParser.parse(html: "<html><body>Sign in to GitHub</body></html>"), [])
    }
}

final class HTMLTextTests: XCTestCase {
    func testEntitiesAreDecodedOnce() {
        XCTAssertEqual(HTMLText.decodeEntities("&amp;lt;"), "&lt;")
        XCTAssertEqual(HTMLText.decodeEntities("a &amp; b &#39; &#x27; &#128512; &unknown;"), "a & b ' ' 😀 &unknown;")
    }

    func testPlainCollapsesWhitespaceAndTags() {
        XCTAssertEqual(HTMLText.plain("  <b>Hello</b>\n   <i>world</i>&nbsp;! "), "Hello world !")
    }
}
