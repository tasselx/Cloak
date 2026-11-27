import AppKit
import SwiftUI

enum IconRenderer {
    static func renderPresetIcon(_ preset: DisguisePreset, size: CGFloat = 512) -> NSImage {
        let canvasSize = NSSize(width: size, height: size)
        let image = NSImage(size: canvasSize)
        image.lockFocus()
        defer { image.unlockFocus() }

        guard let ctx = NSGraphicsContext.current?.cgContext else {
            return image
        }

        // Standard macOS Big Sur+ icon inset (~9.5% margin around the squircle)
        let inset = size * 0.095
        let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
        let cornerRadius = rect.width * 0.225
        let squircle = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)

        // Subtle drop shadow
        ctx.saveGState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.38)
        shadow.shadowBlurRadius = size * 0.035
        shadow.shadowOffset = NSSize(width: 0, height: -size * 0.015)
        shadow.set()
        NSColor(hex: preset.bottomHex).setFill()
        squircle.fill()
        ctx.restoreGState()

        // Main vertical gradient background
        ctx.saveGState()
        squircle.addClip()
        let topColor = NSColor(hex: preset.topHex)
        let bottomColor = NSColor(hex: preset.bottomHex)
        if let gradient = NSGradient(starting: topColor, ending: bottomColor) {
            gradient.draw(in: rect, angle: -90)
        }

        // Subtle radial ambient glow behind symbol
        let accent = NSColor(hex: preset.accentHex)
        let glowCenter = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.08)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let glowColors = [
            accent.withAlphaComponent(0.18).cgColor,
            accent.withAlphaComponent(0.0).cgColor
        ] as CFArray
        if let radial = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(
                radial,
                startCenter: glowCenter,
                startRadius: 0,
                endCenter: glowCenter,
                endRadius: rect.width * 0.55,
                options: []
            )
        }
        ctx.restoreGState()

        // Subtle 1pt top-lit hairline inner stroke
        let strokeRect = rect.insetBy(dx: size * 0.004, dy: size * 0.004)
        let strokePath = NSBezierPath(roundedRect: strokeRect, xRadius: cornerRadius - 1, yRadius: cornerRadius - 1)
        strokePath.lineWidth = max(1.0, size * 0.006)
        NSColor.white.withAlphaComponent(0.14).setStroke()
        strokePath.stroke()

        // Center SF Symbol
        let symbolPointSize = rect.width * 0.42
        let config = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .medium)
            .applying(.init(paletteColors: [accent]))
        if let symbol = NSImage(systemSymbolName: preset.symbolName, accessibilityDescription: preset.displayName)?
            .withSymbolConfiguration(config) {
            let symSize = symbol.size
            let drawRect = NSRect(
                x: rect.midX - symSize.width / 2,
                y: rect.midY - symSize.height / 2,
                width: symSize.width,
                height: symSize.height
            )
            symbol.draw(in: drawRect)
        }

        return image
    }

    static func resolveDisguiseIcon(for item: CloakedAppItem, size: CGFloat = 512) -> NSImage {
        if item.presetID == "custom",
           let custom = PersistenceStore.shared.loadCustomIcon(filename: item.customIconFilename) {
            return custom
        }
        let preset = DisguisePreset.preset(for: item.presetID) ?? DisguisePreset.builtIn[0]
        return renderPresetIcon(preset, size: size)
    }

    static func currentAppIcon(at path: String) -> NSImage {
        let icon = NSWorkspace.shared.icon(forFile: path)
        icon.size = NSSize(width: 64, height: 64)
        return icon
    }
}

extension NSColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }
}

extension Color {
    init(hex: String) {
        self.init(nsColor: NSColor(hex: hex))
    }
}
