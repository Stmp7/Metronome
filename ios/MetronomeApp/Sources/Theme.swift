import SwiftUI

extension Color {
    /// 0xRRGGBB colour in sRGB.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

struct ShadowSpec {
    var color: Color
    var radius: CGFloat
    var x: CGFloat = 0
    var y: CGFloat = 0
}

/// Soft-matte palette. Values come straight from docs/design/prototypes/MainDark|MainLight.
struct AppTheme {
    let isDark: Bool

    // Screen background
    let bgTop: Color
    let bgMid: Color
    let bgBottom: Color

    // Raised soft surface (buttons, chips, cards)
    let surfaceTop: Color
    let surfaceBottom: Color
    let drop: ShadowSpec
    let highlight: ShadowSpec
    let rim: Color

    // Text and icons
    let text: Color
    let label: Color
    let icon: Color
    let dimDot: Color

    // Knob
    let knobStops: [Gradient.Stop]
    let knobCenter: UnitPoint
    let knobDrop1: ShadowSpec
    let knobDrop2: ShadowSpec
    let knobInnerTop: ShadowSpec
    let knobInnerBottom: ShadowSpec

    // Recessed well
    let wellTop: Color
    let wellBottom: Color
    let wellCenter: UnitPoint
    let wellInnerA: ShadowSpec
    let wellInnerB: ShadowSpec

    // Orange cap
    let capContact: ShadowSpec
    let capGlowIdle: Color
    let capGlowPlaying: Color
    let capHighlight: Color

    static let accent = Color(hex: 0xFF6A1A)
    static let accentLight = Color(hex: 0xFF9D63)
    static let accentDeep = Color(hex: 0xE4560B)

    static let dark = AppTheme(
        isDark: true,
        bgTop: Color(hex: 0x27282C), bgMid: Color(hex: 0x17181A), bgBottom: Color(hex: 0x101113),
        surfaceTop: Color(hex: 0x2B2C30), surfaceBottom: Color(hex: 0x1C1D20),
        drop: ShadowSpec(color: .black.opacity(0.55), radius: 8, x: 6, y: 8),
        highlight: ShadowSpec(color: .white.opacity(0.04), radius: 4, x: -3, y: -3),
        rim: .white.opacity(0.08),
        text: Color(hex: 0xF2F3F5), label: Color(hex: 0x9A9EA6), icon: Color(hex: 0xE9EAEC), dimDot: Color(hex: 0x4A4C52),
        knobStops: [
            .init(color: Color(hex: 0x3A3C41), location: 0),
            .init(color: Color(hex: 0x25262A), location: 0.45),
            .init(color: Color(hex: 0x18191B), location: 1)],
        knobCenter: UnitPoint(x: 0.5, y: 0.18),
        knobDrop1: ShadowSpec(color: .black.opacity(0.7), radius: 25, x: 0, y: 34),
        knobDrop2: ShadowSpec(color: .black.opacity(0.55), radius: 9, x: 0, y: 10),
        knobInnerTop: ShadowSpec(color: .white.opacity(0.14), radius: 1, x: 0, y: 2),
        knobInnerBottom: ShadowSpec(color: .black.opacity(0.6), radius: 4, x: 0, y: -3),
        wellTop: Color(hex: 0x2A2B2F), wellBottom: Color(hex: 0x141517), wellCenter: UnitPoint(x: 0.5, y: 0.8),
        wellInnerA: ShadowSpec(color: .black.opacity(0.8), radius: 7, x: 0, y: 6),
        wellInnerB: ShadowSpec(color: .white.opacity(0.06), radius: 0, x: 0, y: -1),
        capContact: ShadowSpec(color: .black.opacity(0.5), radius: 4, x: 0, y: 4),
        capGlowIdle: AppTheme.accent.opacity(0.35), capGlowPlaying: AppTheme.accent.opacity(0.5),
        capHighlight: .white.opacity(0.55))

    static let light = AppTheme(
        isDark: false,
        bgTop: Color(hex: 0xF3F2F0), bgMid: Color(hex: 0xEDECE9), bgBottom: Color(hex: 0xE8E7E4),
        surfaceTop: Color(hex: 0xFBFAF9), surfaceBottom: Color(hex: 0xE9E8E5),
        drop: ShadowSpec(color: Color(hex: 0x827C70, opacity: 0.32), radius: 8, x: 6, y: 8),
        highlight: ShadowSpec(color: .white.opacity(0.95), radius: 7, x: -6, y: -6),
        rim: .white,
        text: Color(hex: 0x262629), label: Color(hex: 0x6C6B67), icon: Color(hex: 0x34343A), dimDot: Color(hex: 0xC3C1BB),
        knobStops: [
            .init(color: Color(hex: 0xFFFFFF), location: 0),
            .init(color: Color(hex: 0xF0EFEC), location: 0.55),
            .init(color: Color(hex: 0xE0DEDB), location: 1)],
        knobCenter: UnitPoint(x: 0.34, y: 0.24),
        knobDrop1: ShadowSpec(color: Color(hex: 0x827C70, opacity: 0.38), radius: 23, x: 22, y: 28),
        knobDrop2: ShadowSpec(color: .white.opacity(0.95), radius: 16, x: -16, y: -16),
        knobInnerTop: ShadowSpec(color: .white, radius: 1, x: 0, y: 2),
        knobInnerBottom: ShadowSpec(color: Color(hex: 0x969084, opacity: 0.25), radius: 5, x: 0, y: -4),
        wellTop: Color(hex: 0xF6F5F3), wellBottom: Color(hex: 0xE4E2DE), wellCenter: UnitPoint(x: 0.5, y: 0.85),
        wellInnerA: ShadowSpec(color: Color(hex: 0x8C867A, opacity: 0.35), radius: 7, x: 6, y: 8),
        wellInnerB: ShadowSpec(color: .white.opacity(0.9), radius: 6, x: -6, y: -6),
        capContact: ShadowSpec(color: Color(hex: 0x783C14, opacity: 0.25), radius: 4, x: 0, y: 4),
        capGlowIdle: AppTheme.accent.opacity(0.38), capGlowPlaying: AppTheme.accent.opacity(0.45),
        capHighlight: .white.opacity(0.6))

    static func forScheme(_ scheme: ColorScheme) -> AppTheme { scheme == .dark ? .dark : .light }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AppTheme.dark
}

extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Injects the palette matching the current system appearance.
private struct ThemedRoot: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.environment(\.theme, AppTheme.forScheme(scheme))
    }
}

extension View {
    func themed() -> some View { modifier(ThemedRoot()) }
}

// MARK: - Fonts

enum AppFont {
    /// The big thin BPM number.
    static func bpm(_ size: CGFloat = 112) -> Font { .system(size: size, weight: .light, design: .rounded) }
    /// Small tracked caps labels (apply `.tracking` and `.textCase` with `.smallCaps()` as needed).
    static func caps(_ size: CGFloat = 11, weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func body(_ size: CGFloat = 15, weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .rounded) }
}

extension View {
    /// Small uppercase label with wide tracking, like "TAP TEMPO".
    func capsLabel(size: CGFloat = 11, tracking: CGFloat = 3.2) -> some View {
        self.font(AppFont.caps(size)).tracking(tracking)
    }
}

// MARK: - Backgrounds and raised surfaces

struct AppBackground: View {
    @Environment(\.theme) private var theme
    var body: some View {
        Group {
            if theme.isDark {
                RadialGradient(colors: [theme.bgTop, theme.bgMid, theme.bgBottom],
                               center: .top, startRadius: 0, endRadius: 560)
            } else {
                LinearGradient(colors: [theme.bgTop, theme.bgBottom], startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
    }
}

/// A raised matte surface: diagonal gradient, top rim light, dual outer shadows.
struct SoftRaised<S: Shape>: View {
    @Environment(\.theme) private var theme
    let shape: S
    var pressed: Bool = false

    var body: some View {
        shape
            .fill(LinearGradient(colors: [theme.surfaceTop, theme.surfaceBottom],
                                 startPoint: .topLeading, endPoint: .bottomTrailing)
                .shadow(.inner(color: theme.rim, radius: 0, x: 0, y: 1)))
            .shadow(color: theme.drop.color, radius: theme.drop.radius, x: theme.drop.x, y: theme.drop.y)
            .shadow(color: theme.highlight.color, radius: theme.highlight.radius, x: theme.highlight.x, y: theme.highlight.y)
    }
}

/// A pressed-in surface for selected segments and slider tracks.
struct SoftInset<S: Shape>: View {
    @Environment(\.theme) private var theme
    let shape: S
    var body: some View {
        shape.fill(
            LinearGradient(colors: [theme.wellBottom, theme.wellTop], startPoint: .top, endPoint: .bottom)
                .shadow(.inner(color: theme.wellInnerA.color, radius: 4, x: 0, y: 3))
                .shadow(.inner(color: theme.wellInnerB.color, radius: 2, x: 0, y: -1)))
    }
}

/// Button style with the soft press-in scale. Honours Reduce Motion.
struct SoftPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration)
    }
    private struct PressBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.95 : 1)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
        }
    }
}
