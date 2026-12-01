import SwiftUI

/// Look and feel shared by the widget and the app window: a warm terracotta accent, rank badges,
/// green growth pills, thin comparison bars, soft bordered cards.
enum TrendingTheme {
    static let accent = Color(red: 0.835, green: 0.455, blue: 0.333)       // #D57455
    static let accentLight = Color(red: 0.93, green: 0.60, blue: 0.45)

    /// Accent used for text: darker in light mode so small labels stay readable.
    static func accentText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.95, green: 0.62, blue: 0.48) : Color(red: 0.70, green: 0.33, blue: 0.19)
    }
    static func positive(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.33, green: 0.82, blue: 0.52) : Color(red: 0.07, green: 0.56, blue: 0.29)
    }
}

/// Soft warm glow in the top-left corner over the system background.
public struct TrendingWidgetBackground: View {
    @Environment(\.colorScheme) private var scheme
    public init() {}
    public var body: some View {
        ZStack {
            Rectangle().fill(.background)
            RadialGradient(colors: [TrendingTheme.accent.opacity(scheme == .dark ? 0.17 : 0.11), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 280)
        }
    }
}

struct BrandTile: View {
    let size: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(LinearGradient(colors: [TrendingTheme.accentLight, TrendingTheme.accent],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "flame.fill")
                    .font(.system(size: size * 0.55, weight: .bold))
                    .foregroundStyle(.white)
            )
            .shadow(color: TrendingTheme.accent.opacity(0.35), radius: size * 0.14, y: size * 0.05)
    }
}

/// #1 gold, #2 silver, #3 bronze, the rest a quiet gray square.
struct RankBadge: View {
    let rank: Int
    var size: CGFloat = 18

    var body: some View {
        Text("\(rank)")
            .font(.system(size: size * 0.54, weight: .bold, design: .rounded))
            .foregroundStyle(textColor)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).fill(fill))
    }

    private var fill: Color {
        switch rank {
        case 1: return Color(red: 0.96, green: 0.78, blue: 0.26)
        case 2: return Color(red: 0.80, green: 0.82, blue: 0.85)
        case 3: return Color(red: 0.87, green: 0.65, blue: 0.45)
        default: return Color.primary.opacity(0.07)
        }
    }
    private var textColor: Color {
        switch rank {
        case 1: return Color(red: 0.36, green: 0.24, blue: 0.02)
        case 2: return Color(red: 0.25, green: 0.27, blue: 0.30)
        case 3: return Color(red: 0.40, green: 0.22, blue: 0.08)
        default: return Color.secondary
        }
    }
}

/// "+1,590" in a soft green capsule.
struct GainPill: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    var size: CGFloat = 11

    var body: some View {
        let green = TrendingTheme.positive(scheme)
        Text(text)
            .font(.system(size: size, weight: .semibold).monospacedDigit())
            .foregroundStyle(green)
            .lineLimit(1)
            .padding(.horizontal, size * 0.62)
            .padding(.vertical, size * 0.24)
            .background(Capsule().fill(green.opacity(scheme == .dark ? 0.18 : 0.12)))
    }
}

/// "+617" in green without a capsule, for the small widget's tight rows.
struct GainText: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    var size: CGFloat = 11

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold).monospacedDigit())
            .foregroundStyle(TrendingTheme.positive(scheme))
            .lineLimit(1)
    }
}

/// Thin bar comparing one repo's gain with the biggest gain in the list.
struct GainBar: View {
    let fraction: Double
    var height: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [TrendingTheme.accentLight, TrendingTheme.accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(height * 1.6, geo.size.width * min(max(fraction, 0), 1)))
            }
        }
        .frame(height: height)
    }
}

/// Small tinted capsule: the period ("Today"), or "Offline".
struct PeriodChip: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    var offline = false

    var body: some View {
        HStack(spacing: 3) {
            if offline { Image(systemName: "wifi.slash").font(.system(size: 8, weight: .bold)) }
            Text(text)
                .font(.system(size: 9.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(offline ? Color.secondary : TrendingTheme.accentText(scheme))
        .padding(.horizontal, 7)
        .padding(.vertical, 2.5)
        .background(Capsule().fill(offline ? Color.primary.opacity(0.07) : TrendingTheme.accent.opacity(scheme == .dark ? 0.20 : 0.13)))
    }
}

struct LanguageDot: View {
    let hex: String?
    var size: CGFloat = 7
    var body: some View {
        Circle()
            .fill(Color(hex: hex) ?? Color.secondary.opacity(0.35))
            .frame(width: size, height: size)
    }
}

extension Color {
    /// "#3572A5" or "#35A" (case-insensitive); anything else gives nil.
    init?(hex: String?) {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), s.hasPrefix("#") else { return nil }
        s.removeFirst()
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

extension View {
    /// Soft bordered rounded card, like the panels on a web dashboard.
    func trendingCard(cornerRadius: CGFloat = 12) -> some View { modifier(TrendingCard(cornerRadius: cornerRadius)) }
}

private struct TrendingCard: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let cornerRadius: CGFloat
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.primary.opacity(scheme == .dark ? 0.05 : 0.028)))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(scheme == .dark ? 0.10 : 0.09), lineWidth: 1))
    }
}
