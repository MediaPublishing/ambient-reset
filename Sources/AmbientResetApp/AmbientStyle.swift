import AmbientResetCore
import AppKit
import SwiftUI

struct AmbientPaletteColors {
    let primary: Color
    let secondary: Color
    let highlight: Color
    let wash: Color
}

enum AmbientStyle {
    static let panelSize = CGSize(width: 350, height: 408)

    static let textPrimary = Color(red: 0.12, green: 0.17, blue: 0.19)
    static let textSecondary = Color(red: 0.33, green: 0.40, blue: 0.42)
    static let textQuiet = Color(red: 0.47, green: 0.53, blue: 0.55)
    static let canvas = Color(red: 0.94, green: 0.975, blue: 0.98)

    static func palette(for palette: GlowPalette) -> AmbientPaletteColors {
        switch palette {
        case .arctic:
            AmbientPaletteColors(
                primary: Color(red: 0.20, green: 0.78, blue: 0.88),
                secondary: Color(red: 0.50, green: 0.88, blue: 0.94),
                highlight: Color(red: 0.85, green: 0.98, blue: 0.99),
                wash: Color(red: 0.76, green: 0.95, blue: 0.97)
            )
        case .pearl:
            AmbientPaletteColors(
                primary: Color(red: 0.60, green: 0.72, blue: 0.75),
                secondary: Color(red: 0.78, green: 0.84, blue: 0.82),
                highlight: Color(red: 0.99, green: 0.96, blue: 0.88),
                wash: Color(red: 0.91, green: 0.95, blue: 0.94)
            )
        case .sage:
            AmbientPaletteColors(
                primary: Color(red: 0.31, green: 0.68, blue: 0.57),
                secondary: Color(red: 0.60, green: 0.82, blue: 0.69),
                highlight: Color(red: 0.91, green: 0.97, blue: 0.84),
                wash: Color(red: 0.80, green: 0.92, blue: 0.85)
            )
        case .dawn:
            AmbientPaletteColors(
                primary: Color(red: 0.91, green: 0.47, blue: 0.32),
                secondary: Color(red: 0.97, green: 0.67, blue: 0.46),
                highlight: Color(red: 1.00, green: 0.92, blue: 0.71),
                wash: Color(red: 0.99, green: 0.82, blue: 0.73)
            )
        case .dusk:
            AmbientPaletteColors(
                primary: Color(red: 0.43, green: 0.48, blue: 0.86),
                secondary: Color(red: 0.65, green: 0.61, blue: 0.91),
                highlight: Color(red: 0.85, green: 0.83, blue: 0.98),
                wash: Color(red: 0.76, green: 0.81, blue: 0.96)
            )
        }
    }

    static func phaseColor(for role: CuePhaseRole?, palette: GlowPalette) -> Color {
        let colors = self.palette(for: palette)
        return switch role {
        case .topUp: colors.secondary
        case .pause: colors.highlight
        default: colors.primary
        }
    }

    static func phaseNSColor(for role: CuePhaseRole?, palette: GlowPalette) -> NSColor {
        NSColor(phaseColor(for: role, palette: palette))
    }
}

struct LuminousPanelBackground: View {
    let palette: GlowPalette

    var body: some View {
        let colors = AmbientStyle.palette(for: palette)
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Rectangle().fill(Color(red: 0.96, green: 0.985, blue: 0.985).opacity(0.74))
            RadialGradient(
                colors: [colors.wash.opacity(0.74), colors.wash.opacity(0.20), .clear],
                center: .topTrailing,
                startRadius: 4,
                endRadius: 290
            )
            RadialGradient(
                colors: [colors.highlight.opacity(0.30), .clear],
                center: .bottomLeading,
                startRadius: 1,
                endRadius: 250
            )
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.55), value: palette)
    }
}

struct QuietActionButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? tint : AmbientStyle.textSecondary)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}
