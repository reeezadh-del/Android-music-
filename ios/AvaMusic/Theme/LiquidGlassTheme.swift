import SwiftUI

enum LiquidGlassPalette {
    static let appleRedLight = Color(red: 0.980, green: 0.176, blue: 0.282) // #FA2D48
    static let appleRedDark = Color(red: 1.000, green: 0.216, blue: 0.373)  // #FF375F
    static let iosBlueLight = Color(red: 0.000, green: 0.478, blue: 1.000)  // #007AFF
    static let iosBlueDark = Color(red: 0.039, green: 0.518, blue: 1.000)   // #0A84FF

    static func accentBlue(for scheme: ColorScheme) -> Color {
        scheme == .dark ? iosBlueDark : iosBlueLight
    }

    static func accentRed(for scheme: ColorScheme) -> Color {
        scheme == .dark ? appleRedDark : appleRedLight
    }

    static func canvasBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark ? .black : .white
    }

    static func elevatedCard(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.110, green: 0.110, blue: 0.118) : Color(red: 0.949, green: 0.949, blue: 0.969)
    }

    static func glassCapsuleBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.102, green: 0.102, blue: 0.114).opacity(0.92)
            : Color(red: 0.965, green: 0.965, blue: 0.980).opacity(0.94)
    }

    static func activeTabPill(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.169, green: 0.169, blue: 0.188)
            : Color(red: 0.890, green: 0.894, blue: 0.925)
    }

    static func specularRimGradient(for scheme: ColorScheme) -> LinearGradient {
        LinearGradient(
            colors: [
                scheme == .dark ? Color.white.opacity(0.22) : Color.black.opacity(0.10),
                scheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.03)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct LiquidGlassCapsuleModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: Capsule())
            .background(LiquidGlassPalette.glassCapsuleBackground(for: colorScheme), in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(LiquidGlassPalette.specularRimGradient(for: colorScheme), lineWidth: 0.85)
            )
            .shadow(
                color: colorScheme == .dark ? Color.black.opacity(0.45) : Color.black.opacity(0.10),
                radius: 14,
                x: 0,
                y: 6
            )
    }
}

extension View {
    func liquidGlassCapsule() -> some View {
        modifier(LiquidGlassCapsuleModifier())
    }
}
