import AppKit
import DuesData
import Testing

/// macOS의 SVG 해석기는 `0 01-1.873.8914.0766`처럼 붙여 쓴 호 플래그를 잘못 읽을 때가 있다. 오류 없이 모양만 틀어진다.
@Suite struct LogoRenderingTests {
    @Test(arguments: ServicePreset.all.filter { $0.glyphURL != nil }.map(\.name))
    func arcFlagsAreReadCorrectly(name: String) throws {
        let url = try #require(ServicePreset.all.first { $0.name == name }?.glyphURL)
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(try pixels(source) == pixels(separatingArcFlags(source)), "\(name)")
    }

    private func separatingArcFlags(_ svg: String) -> String {
        svg.replacing(/[aA][^a-zA-Z"]*/) { arc in
            let number = /[\s,]*([-+]?(?:\d+\.?\d*|\.\d+))/
            let flag = /[\s,]*([01])/
            var rest = arc.output.dropFirst()
            var values: [Substring] = []
            while let match = rest.prefixMatch(
                of: [3, 4].contains(values.count % 7) ? flag : number)
            {
                values.append(match.output.1)
                rest = rest[match.range.upperBound...]
            }
            return values.isEmpty
                ? String(arc.output) : arc.output.prefix(1) + values.joined(separator: " ")
        }
    }

    private func pixels(_ svg: String) throws -> Data {
        let image = try #require(NSImage(data: Data(svg.utf8)))
        let side = 96
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: side * 4, bitsPerPixel: 32))
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        context.flushGraphics()
        return Data(bytes: try #require(bitmap.bitmapData), count: side * side * 4)
    }
}
