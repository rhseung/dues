import DuesCore
import DuesData
import SwiftUI

struct ServiceIconView: View {
    let icon: ServiceIcon
    let name: String
    var size: CGFloat = 30

    var body: some View {
        let color = PlatformColor(hex: icon.backgroundHex(for: name) ?? icon.tint)
        let preset = icon.symbol == nil && icon.image == nil ? ServicePreset.matching(name) : nil
        ZStack {
            if let image = icon.image.flatMap(LogoLibrary.bitmap) {
                Circle().fill(.white)
                Image(decorative: image, scale: 1).resizable().interpolation(.high).scaledToFill()
            } else if let preset,
                let logo = LogoLibrary.shared.logo(
                    for: preset, prefersGlyph: icon.hasChosenColor(for: preset))
            {
                if logo.isTemplate {
                    Circle().fill(Color(platform: color).gradient)
                    placed(logo).foregroundStyle(
                        preset.glyphColorHex.map { Color(hex: $0) } ?? color.readableForeground)
                } else {
                    let background = logo.backgroundHex ?? preset.logoBackgroundHex
                    Circle().fill(background.map { Color(hex: $0) } ?? .white)
                    placed(logo)
                }
            } else {
                Circle().fill(Color(platform: color).gradient)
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

    private func placed(_ logo: LogoLibrary.Logo) -> some View {
        let frame = logo.frame
        return Image(decorative: logo.image, scale: 1)
            .renderingMode(logo.isTemplate ? .template : .original).resizable().interpolation(.high)
            .frame(width: frame.width * size, height: frame.height * size)
            .offset(x: (frame.midX - 0.5) * size, y: (frame.midY - 0.5) * size)
    }

    @ViewBuilder private var mark: some View {
        let text = icon.symbol.flatMap { $0.isEmpty ? nil : $0 } ?? String(name.prefix(1))
        if text.count > 2, LogoLibrary.hasSymbol(text) {
            Image(systemName: text).font(.system(size: size * 0.45, weight: .semibold))
        } else {
            Text(text.prefix(2)).font(.system(size: size * 0.46, weight: .heavy))
        }
    }
}

extension ServiceIcon {
    var tint: String { colorHex ?? "8E8E93" }
}

extension Subscription {
    var accent: Color { Color(hex: icon.accentHex(for: name) ?? icon.tint) }
}
