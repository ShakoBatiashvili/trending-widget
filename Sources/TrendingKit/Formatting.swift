import Foundation

public enum Formatting {
    /// 999 -> "999", 1_250 -> "1.3k", 31_570 -> "31.6k", 694_000 -> "694k", 1_300_000 -> "1.3M".
    public static func compact(_ n: Int) -> String {
        switch n {
        case ..<1_000: return "\(n)"
        case ..<100_000: return scaled(n, unit: 1_000, suffix: "k")
        case ..<1_000_000: return "\(n / 1_000)k"
        default: return scaled(n, unit: 1_000_000, suffix: "M")
        }
    }

    /// "just now", "2 hours ago" (or "2 hr. ago" abbreviated). English, like the rest of the UI.
    public static func relative(_ date: Date, now: Date = Date(), abbreviated: Bool = false) -> String {
        if abs(now.timeIntervalSince(date)) < 45 { return "just now" }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.unitsStyle = abbreviated ? .abbreviated : .full
        return formatter.localizedString(for: date, relativeTo: now)
    }

    /// 1258 -> "+1,258" (GitHub-style grouping, whatever the Mac's region).
    public static func gain(_ n: Int) -> String { "+" + grouped(n) }

    public static func grouped(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_US")
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }

    /// One decimal place, rounded half up (String(format:) rounds half to even: 1250 would give "1.2k").
    private static func scaled(_ n: Int, unit: Int, suffix: String) -> String {
        let tenths = Int((Double(n) / Double(unit) * 10).rounded(.toNearestOrAwayFromZero))
        let whole = tenths / 10, fraction = tenths % 10
        return (fraction == 0 ? "\(whole)" : "\(whole).\(fraction)") + suffix
    }
}
