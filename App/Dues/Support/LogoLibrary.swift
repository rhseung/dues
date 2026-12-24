import AppKit
import DuesData
import Observation

@Observable
final class LogoLibrary {
    struct Logo {
        let image: NSImage
        /// 배경까지 칠해진 앱 아이콘. 원에 꽉 채워 보여 준다.
        let fillsFrame: Bool
    }

    static let shared = LogoLibrary()

    private var logos: [ServicePreset.ID: Logo]
    @ObservationIgnored private let cache = LogoCache()

    private init() {
        logos = [:]
        for preset in ServicePreset.all {
            guard let image = Self.glyph(for: preset) else { continue }
            image.isTemplate = true
            logos[preset.id] = Logo(image: image, fillsFrame: false)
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
        logos[preset.id] = Logo(image: image, fillsFrame: bitmap.reachesEdges)
    }
}

extension NSBitmapImageRep {
    /// 네 변의 가운데가 모두 칠해져 있으면 배경이 있는 아이콘이다. 모서리는 둥글게 비어 있을 수 있다.
    fileprivate var reachesEdges: Bool {
        let (right, bottom) = (pixelsWide - 1, pixelsHigh - 1)
        let points = [(right / 2, 0), (right / 2, bottom), (0, bottom / 2), (right, bottom / 2)]
        return points.allSatisfy { (colorAt(x: $0.0, y: $0.1)?.alphaComponent ?? 0) > 0.9 }
    }
}
