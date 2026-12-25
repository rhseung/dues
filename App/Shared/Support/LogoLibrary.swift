import DuesData
import ImageIO
import Observation
import SwiftUI

@Observable
final class LogoLibrary {
    struct Logo {
        let image: CGImage
        let layout: LogoLayout
        /// 색 없이 모양만 쓰는 로고.
        let isTemplate: Bool

        init?(_ image: CGImage, isTemplate: Bool) {
            guard let layout = LogoLayout(image, isTemplate: isTemplate) else { return nil }
            (self.image, self.layout, self.isTemplate) = (image, layout, isTemplate)
        }
    }

    static let shared = LogoLibrary()

    /// 가장 크게 보이는 상세 화면의 로고도 3배 화면에서 흐려지지 않는 크기.
    static let glyphSide = 256

    private var logos: [ServicePreset.ID: Logo] = [:]
    @ObservationIgnored private let cache = LogoCache()

    private init() {
        for preset in ServicePreset.all {
            guard let image = Self.glyph(for: preset) else { continue }
            logos[preset.id] = Logo(image, isTemplate: true)
        }
    }

    private static func glyph(for preset: ServicePreset) -> CGImage? {
        if let name = preset.systemGlyph { return symbol(name) }
        return preset.glyphURL.flatMap { GlyphImage.draw(contentsOf: $0, side: glyphSide) }
    }

    func logo(for preset: ServicePreset) -> Logo? { logos[preset.id] }

    func load(_ preset: ServicePreset) async {
        guard logos[preset.id] == nil, let data = await cache.logo(for: preset),
            let image = Self.bitmap(data)
        else { return }
        logos[preset.id] = Logo(image, isTemplate: false)
    }

    /// 파일에 든 그림 중 가장 큰 것. ICO에는 여러 크기가 함께 들어 있다.
    static func bitmap(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return (0..<CGImageSourceGetCount(source))
            .compactMap { CGImageSourceCreateImageAtIndex(source, $0, nil) }
            .max { $0.width < $1.width }
    }
}
