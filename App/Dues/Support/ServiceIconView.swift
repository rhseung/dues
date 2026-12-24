import AppKit
import DuesData
import SwiftUI

struct ServiceIconView: View {
    let icon: ServiceIcon
    let name: String
    var size: CGFloat = 30

    var body: some View {
        let color = NSColor(hex: icon.tint)
        let preset = icon.symbol == nil ? ServicePreset.matching(name) : nil
        ZStack {
            if let preset, let logo = LogoLibrary.shared.logo(for: preset) {
                if logo.fillsFrame {
                    Image(nsImage: logo.image).resizable().interpolation(.high).scaledToFill()
                } else if logo.image.isTemplate {
                    Circle().fill(Color(nsColor: color).gradient)
                    fitted(logo.image)
                        .foregroundStyle(
                            preset.glyphColorHex.map { Color(hex: $0) } ?? color.readableForeground)
                } else {
                    Circle().fill(.white)
                    fitted(logo.image)
                }
            } else {
                Circle().fill(Color(nsColor: color).gradient)
                mark.foregroundStyle(color.readableForeground)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .overlay { Circle().strokeBorder(.white.opacity(0.14)) }
        .shadow(color: .black.opacity(0.25), radius: size / 16, y: 1)
        .task(id: preset?.id) {
            if let preset { await LogoLibrary.shared.load(preset) }
        }
        .accessibilityHidden(true)
    }

    private func fitted(_ image: NSImage) -> some View {
        Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
            .frame(width: size * 0.58, height: size * 0.58)
    }

    @ViewBuilder private var mark: some View {
        let text = icon.symbol.flatMap { $0.isEmpty ? nil : $0 } ?? String(name.prefix(1))
        if text.count > 2, NSImage(systemSymbolName: text, accessibilityDescription: nil) != nil {
            Image(systemName: text).font(.system(size: size * 0.45, weight: .semibold))
        } else {
            Text(text.prefix(2)).font(.system(size: size * 0.46, weight: .heavy))
        }
    }
}

extension ServiceIcon {
    var tint: String { colorHex ?? "8E8E93" }
}
