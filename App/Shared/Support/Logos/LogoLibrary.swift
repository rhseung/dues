import DuesData
import ImageIO
import Observation
import SwiftUI

@Observable
final class LogoLibrary {
    struct Logo {
        let image: CGImage
        /// 지름이 1인 원에서 `image`를 놓을 자리.
        let frame: CGRect
        let backgroundHex: String?
        /// 색 없이 모양만 쓰는 로고.
        let isTemplate: Bool

        init?(_ image: CGImage, isTemplate: Bool) {
            guard let layout = LogoLayout(image, isTemplate: isTemplate) else { return nil }
            let (width, height) = (CGFloat(image.width), CGFloat(image.height))
            let part = CGRect(
                x: layout.visible.minX * width, y: layout.visible.minY * height,
                width: layout.visible.width * width, height: layout.visible.height * height
            ).integral
            let flat = layout.backgroundHex.flatMap { LogoBackground.flatten(image, to: $0) }
            guard let cropped = (flat ?? image).cropping(to: part) else { return nil }
            let whole = layout.frame
            frame = CGRect(
                x: whole.minX + part.minX / width * whole.width,
                y: whole.minY + part.minY / height * whole.height,
                width: CGFloat(cropped.width) / width * whole.width,
                height: CGFloat(cropped.height) / height * whole.height)
            (self.image, self.isTemplate) = (cropped, isTemplate)
            backgroundHex = layout.backgroundHex
        }
    }

    static let shared = LogoLibrary()

    /// 가장 크게 보이는 상세 화면의 로고도 3배 화면에서 흐려지지 않는 크기.
    static let glyphSide = 256

    /// 단색 로고를 대신하려면 이보다 커야 한다. 작은 파비콘보다는 담아 둔 단색 로고가 또렷하다.
    private static let minimumWidth = 96

    private var glyphs: [ServicePreset.ID: Logo] = [:]
    private var downloads: [ServicePreset.ID: Logo] = [:]
    @ObservationIgnored private let cache = LogoCache()

    private init() {
        for preset in ServicePreset.all {
            guard let image = Self.glyph(for: preset) else { continue }
            glyphs[preset.id] = Logo(image, isTemplate: true)
        }
    }

    private static func glyph(for preset: ServicePreset) -> CGImage? {
        if let name = preset.systemGlyph { return symbol(name) }
        return preset.glyphURL.flatMap { GlyphImage.draw(contentsOf: $0, side: glyphSide) }
    }

    /// 사이트에서 받은 실제 아이콘이 먼저다. 바탕색을 직접 고른 구독은 그 색이 보이도록 단색 로고를 쓴다.
    func logo(for preset: ServicePreset, prefersGlyph: Bool = false) -> Logo? {
        let (glyph, download) = (glyphs[preset.id], downloads[preset.id])
        return prefersGlyph ? glyph ?? download : download ?? glyph
    }

    func load(_ preset: ServicePreset) async {
        guard downloads[preset.id] == nil, let data = await cache.logo(for: preset),
            let image = Self.bitmap(data),
            glyphs[preset.id] == nil || image.width >= Self.minimumWidth
        else { return }
        downloads[preset.id] = Logo(image, isTemplate: false)
    }

    /// 파일에 든 그림 중 가장 큰 것. ICO에는 여러 크기가 함께 들어 있다.
    static func bitmap(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return (0..<CGImageSourceGetCount(source))
            .compactMap { CGImageSourceCreateImageAtIndex(source, $0, nil) }
            .max { $0.width < $1.width }
    }
}
