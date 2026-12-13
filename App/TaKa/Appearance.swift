import SwiftUI

/// App-wide colour scheme, chosen in Settings.
enum Appearance: String, CaseIterable {
    case system
    case light
    case dark
    /// Dark mode with everything tinted red, to keep the eyes adapted to darkness.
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

/// Applies the chosen appearance. Used on the root view and on every sheet,
/// because sheets are presented outside the root view's hierarchy.
struct AppearanceModifier: ViewModifier {
    @AppStorage(Prefs.appearance) private var appearanceRaw = Appearance.system.rawValue

    private var appearance: Appearance {
        Appearance(rawValue: appearanceRaw) ?? .system
    }

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(appearance.colorScheme)
            .tint(appearance == .night ? Color.red : nil)
            .overlay {
                if appearance == .night {
                    // Multiplying with red keeps only the red channel:
                    // white text turns red, black stays black.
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
