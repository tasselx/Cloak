import SwiftUI

enum CloakTheme {
    static let canvas = Color(hex: "0F1012")
    static let sidebar = Color(hex: "141518")
    static let surface = Color(hex: "1A1C20")
    static let surfaceElevated = Color(hex: "22252B")
    static let hairline = Color.white.opacity(0.08)
    static let hairlineStrong = Color.white.opacity(0.14)
    static let primaryText = Color(hex: "F3F4F6")
    static let secondaryText = Color(hex: "9CA3AF")
    static let mutedText = Color(hex: "6B7280")
    static let cloakAccent = Color(hex: "E2E8F0")
    static let stealthGlow = Color(hex: "6366F1")
    static let activeGreen = Color(hex: "34D399")
    static let warningAmber = Color(hex: "F59E0B")
}

/// Abstract folded cloak / stealth layer geometric mark.
struct CloakLogoMark: View {
    var size: CGFloat = 28
    var isActive: Bool = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isActive
                            ? [Color(hex: "2B2F3A"), Color(hex: "14161B")]
                            : [Color(hex: "24262B"), Color(hex: "131417")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                        .strokeBorder(
                            isActive ? CloakTheme.stealthGlow.opacity(0.55) : Color.white.opacity(0.12),
                            lineWidth: 1
                        )
                )

            // Outer cloak hood silhouette
            Canvas { context, canvasSize in
                let w = canvasSize.width
                let h = canvasSize.height

                // Outer draped cloak
                var cloak = Path()
                cloak.move(to: CGPoint(x: w * 0.50, y: h * 0.18))
                cloak.addLine(to: CGPoint(x: w * 0.80, y: h * 0.68))
                cloak.addQuadCurve(
                    to: CGPoint(x: w * 0.50, y: h * 0.82),
                    control: CGPoint(x: w * 0.66, y: h * 0.80)
                )
                cloak.addQuadCurve(
                    to: CGPoint(x: w * 0.20, y: h * 0.68),
                    control: CGPoint(x: w * 0.34, y: h * 0.80)
                )
                cloak.closeSubpath()

                context.fill(
                    cloak,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(isActive ? 0.92 : 0.78),
                            Color.white.opacity(isActive ? 0.38 : 0.28)
                        ]),
                        startPoint: CGPoint(x: w * 0.5, y: h * 0.18),
                        endPoint: CGPoint(x: w * 0.5, y: h * 0.82)
                    )
                )

                // Inner folded shadow mask
                var innerFold = Path()
                innerFold.move(to: CGPoint(x: w * 0.50, y: h * 0.33))
                innerFold.addLine(to: CGPoint(x: w * 0.67, y: h * 0.66))
                innerFold.addQuadCurve(
                    to: CGPoint(x: w * 0.50, y: h * 0.74),
                    control: CGPoint(x: w * 0.58, y: h * 0.73)
                )
                innerFold.addQuadCurve(
                    to: CGPoint(x: w * 0.33, y: h * 0.66),
                    control: CGPoint(x: w * 0.42, y: h * 0.73)
                )
                innerFold.closeSubpath()

                context.fill(innerFold, with: .color(Color(hex: "121316")))

                // Subtle center crease line
                var crease = Path()
                crease.move(to: CGPoint(x: w * 0.50, y: h * 0.18))
                crease.addLine(to: CGPoint(x: w * 0.50, y: h * 0.56))
                context.stroke(
                    crease,
                    with: .color(Color.white.opacity(isActive ? 0.45 : 0.22)),
                    lineWidth: max(0.8, w * 0.03)
                )
            }
        }
        .frame(width: size, height: size)
    }
}
