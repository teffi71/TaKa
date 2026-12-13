import SwiftUI
import TaKaCore

/// App-wide colour scheme, chosen in Settings.
enum Appearance: String, CaseIterable {
    case system
    case light
    case dark
    /// Red on black, to keep the eyes adapted to darkness.
    case night

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark, .night: return .dark
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .night: return "Night (red)"
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// All colours the app's own views use. Night mode has its own red-on-black
/// palette, so nothing relies on tinting tricks for TaKa's own content.
struct Theme {
    let isNight: Bool
    let background: Color
    let card: Color
    let separator: Color
    let text: Color
    let secondaryText: Color
    let heroBackground: Color
    let heroText: Color
    let heroSecondary: Color
    let tableHeader: Color
    let tableStripe: Color
    let tableBorder: Color
    let infoBackground: Color
    let infoText: Color
    let warningBackground: Color
    let warningText: Color
    let exampleBackground: Color
    let exampleText: Color

    private let dark: Bool

    func accent(_ category: CardCategory) -> Color {
        if isNight { return Color(hex: 0xFF4A3D) }
        switch category {
        case .grundlagen: return dark ? Color(hex: 0x6D96F2) : Color(hex: 0x2B5CD6)
        case .funk: return dark ? Color(hex: 0x4CC38A) : Color(hex: 0x1F8A5B)
        case .technik: return dark ? Color(hex: 0xF0954A) : Color(hex: 0xC4610F)
        case .info: return dark ? Color(hex: 0xA0A8B8) : Color(hex: 0x4B5563)
        case .user: return dark ? Color(hex: 0xA0A8B8) : Color(hex: 0x4B5563)
        }
    }

    /// Colour of the tools (Buchstabier-Helfer, DTG-Rechner).
    var toolAccent: Color {
        isNight ? Color(hex: 0xFF4A3D) : (dark ? Color(hex: 0xA98BF0) : Color(hex: 0x6B46C1))
    }

    func iconBackground(_ color: Color) -> Color {
        isNight ? Color(hex: 0x2E0806) : color.opacity(dark ? 0.22 : 0.13)
    }

    /// Filled tiles (favorites): background and text.
    func tileBackground(_ category: CardCategory) -> Color {
        isNight ? Color(hex: 0x2E0806) : accent(category)
    }

    var tileText: Color { isNight ? Color(hex: 0xFF4A3D) : .white }

    static func make(_ appearance: Appearance, scheme: ColorScheme) -> Theme {
        if appearance == .night {
            let red = Color(hex: 0xFF4A3D)
            let red2 = Color(hex: 0xE8483C)
            return Theme(isNight: true,
                         background: .black,
                         card: Color(hex: 0x140302),
                         separator: Color(hex: 0x3A0B08),
                         text: red,
                         secondaryText: red2,
                         heroBackground: Color(hex: 0x1A0403),
                         heroText: red,
                         heroSecondary: red2,
                         tableHeader: Color(hex: 0x2E0806),
                         tableStripe: Color(hex: 0x1A0403),
                         tableBorder: Color(hex: 0x4A0F0B),
                         infoBackground: Color(hex: 0x1A0403),
                         infoText: red,
                         warningBackground: Color(hex: 0x2E0806),
                         warningText: red,
                         exampleBackground: Color(hex: 0x1A0403),
                         exampleText: red,
                         dark: true)
        }
        let dark = scheme == .dark
        return Theme(isNight: false,
                     background: Color(uiColor: .systemGroupedBackground),
                     card: Color(uiColor: .secondarySystemGroupedBackground),
                     separator: Color(uiColor: .separator),
                     text: .primary,
                     secondaryText: .secondary,
                     heroBackground: dark ? Color(hex: 0x1B2D63) : Color(hex: 0x10245C),
                     heroText: .white,
                     heroSecondary: Color(hex: 0xC9D3F0),
                     tableHeader: Color(uiColor: .tertiarySystemFill),
                     tableStripe: Color(uiColor: .quaternarySystemFill),
                     tableBorder: Color(uiColor: .separator),
                     infoBackground: dark ? Color(hex: 0x16264D) : Color(hex: 0xEAF1FE),
                     infoText: dark ? Color(hex: 0x9DB8F5) : Color(hex: 0x1C3F9E),
                     warningBackground: dark ? Color(hex: 0x3D1414) : Color(hex: 0xFDECEC),
                     warningText: dark ? Color(hex: 0xF29B9B) : Color(hex: 0xA31F1F),
                     exampleBackground: Color(uiColor: .tertiarySystemFill),
                     exampleText: .secondary,
                     dark: dark)
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.make(.system, scheme: .light)
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Reads the effective colour scheme and provides the matching theme.
private struct ThemeProvider<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let appearance: Appearance
    let content: Content

    var body: some View {
        content.environment(\.theme, Theme.make(appearance, scheme: scheme))
    }
}

/// Applies the chosen appearance. Used on the root view and on every sheet,
/// because sheets are presented outside the root view's hierarchy.
struct AppearanceModifier: ViewModifier {
    @AppStorage(Prefs.appearance) private var appearanceRaw = Appearance.system.rawValue

    private var appearance: Appearance {
        Appearance(rawValue: appearanceRaw) ?? .system
    }

    func body(content: Content) -> some View {
        ThemeProvider(appearance: appearance, content: content)
            .preferredColorScheme(appearance.colorScheme)
            .tint(appearance == .night ? Color(hex: 0xFF4A3D) : nil)
            .overlay {
                if appearance == .night {
                    // Safety net for system parts (keyboard aside): navigation bar,
                    // search field, menus. Multiplying with red keeps only red.
                    Color(red: 1.0, green: 0.12, blue: 0.08)
                        .blendMode(.multiply)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

extension View {
    func appAppearance() -> some View {
        modifier(AppearanceModifier())
    }
}
