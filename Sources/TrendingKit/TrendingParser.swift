import Foundation

/// Reads repositories out of the HTML of github.com/trending.
///
/// GitHub has no official trending API, so this is a best-effort reader of the public page. It
/// is deliberately forgiving: a row it cannot understand is skipped, and a page it cannot read at
/// all yields an empty list (the client then falls back to the search API).
public enum TrendingParser {
    public static func parse(html: String) -> [TrendingRepo] {
        rowBlocks(in: html).compactMap(parseRow)
    }

    // MARK: Rows

    private static let rowRegex = try! NSRegularExpression(
        pattern: #"<article\b[^>]*\bBox-row\b[^>]*>([\s\S]*?)</article>"#)
    private static let repoLinkRegex = try! NSRegularExpression(
        pattern: #"<h2\b[^>]*>[\s\S]*?<a\b[^>]*\bhref="/([A-Za-z0-9._-]+)/([A-Za-z0-9._-]+)""#)
    private static let paragraphRegex = try! NSRegularExpression(pattern: #"<p\b[^>]*>([\s\S]*?)</p>"#)
    private static let colorRegex = try! NSRegularExpression(
        pattern: #"repo-language-color"\s+style="[^"]*?background-color:\s*(#[0-9A-Fa-f]{3,8})"#)
    private static let languageRegex = try! NSRegularExpression(
        pattern: #"itemprop="programmingLanguage"[^>]*>\s*([^<]+?)\s*<"#)
    private static let starsRegex = try! NSRegularExpression(
        pattern: #"/stargazers"[^>]*>([\s\S]*?)</a>"#)
    private static let gainedRegex = try! NSRegularExpression(
        pattern: #"([0-9][0-9,]*)\s+stars?\s+(?:today|this week|this month)"#)

    static func rowBlocks(in html: String) -> [String] {
        let ns = html as NSString
        return rowRegex.matches(in: html, range: NSRange(location: 0, length: ns.length)).map {
            ns.substring(with: $0.range(at: 1))
        }
    }

    static func parseRow(_ block: String) -> TrendingRepo? {
        guard let link = capture(repoLinkRegex, in: block, groups: [1, 2]) else { return nil }
        let owner = link[0], name = link[1]

        // The description is the first paragraph after the heading.
        var summary: String?
        if let headingEnd = block.range(of: "</h2>") {
            let after = String(block[headingEnd.upperBound...])
            if let p = capture(paragraphRegex, in: after, groups: [1]) {
                let text = HTMLText.plain(p[0])
                summary = text.isEmpty ? nil : text
            }
        }

        let color = capture(colorRegex, in: block, groups: [1])?[0]
        let language = capture(languageRegex, in: block, groups: [1]).map { HTMLText.decodeEntities($0[0]) }
        // The link holds a star icon (an inline <svg>) and then the number, so read its whole text.
        let stars = capture(starsRegex, in: block, groups: [1]).flatMap { Int(digits(in: HTMLText.plain($0[0]))) } ?? 0
        let gained = capture(gainedRegex, in: HTMLText.plain(block), groups: [1])
            .flatMap { Int($0[0].replacingOccurrences(of: ",", with: "")) }

        return TrendingRepo(owner: owner, name: name, summary: summary, language: language,
                            languageColorHex: color, stars: stars, starsGained: gained)
    }

    private static func digits(in s: String) -> String { s.filter(\.isNumber) }

    private static func capture(_ re: NSRegularExpression, in s: String, groups: [Int]) -> [String]? {
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var out: [String] = []
        for g in groups {
            let r = m.range(at: g)
            guard r.location != NSNotFound else { return nil }
            out.append(ns.substring(with: r))
        }
        return out
    }
}
