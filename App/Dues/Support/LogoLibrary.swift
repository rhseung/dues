import AppKit
import DuesData
import Observation

@Observable
final class LogoLibrary {
    struct Logo {
        let image: NSImage
        let layout: LogoLayout

        init?(_ image: NSImage) {
            // 벡터 로고는 원래 크기가 작아서 재기 좋은 크기로 그린다.
            var proposed = CGRect(x: 0, y: 0, width: 128, height: 128)
            if image.isTemplate {
                let ratio = 128 / max(image.size.width, image.size.height)
                proposed.size = CGSize(
                    width: image.size.width * ratio, height: image.size.height * ratio)
            }
            guard let bitmap = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil),
                let layout = LogoLayout(bitmap, isTemplate: image.isTemplate)
            else { return nil }
            (self.image, self.layout) = (image, layout)
        }
    }

    static let shared = LogoLibrary()

    private var logos: [ServicePreset.ID: Logo]
    @ObservationIgnored private let cache = LogoCache()

    private init() {
        logos = [:]
        for preset in ServicePreset.all {
            guard let image = Self.glyph(for: preset) else { continue }
            image.isTemplate = true
            logos[preset.id] = Logo(image)
        }
    }

    private static func glyph(for preset: ServicePreset) -> NSImage? {
        if let name = preset.systemGlyph {
            // 화면에서 늘려 그리므로 크기는 상관없고 선 굵기만 로고에 맞춘다.
            return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 48, weight: .bold))
        }
        return preset.glyphURL.flatMap(NSImage.init(contentsOf:))
    }

    func logo(for preset: ServicePreset) -> Logo? { logos[preset.id] }

    func load(_ preset: ServicePreset) async {
        guard logos[preset.id] == nil, let data = await cache.logo(for: preset),
            let bitmap = NSBitmapImageRep.imageReps(with: data)
                .compactMap({ $0 as? NSBitmapImageRep }).max(by: { $0.pixelsWide < $1.pixelsWide })
        else { return }
        let image = NSImage(size: NSSize(width: bitmap.pixelsWide, height: bitmap.pixelsHigh))
        image.addRepresentation(bitmap)
        logos[preset.id] = Logo(image)
    }
}
