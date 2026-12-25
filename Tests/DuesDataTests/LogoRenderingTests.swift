import AppKit
import Testing

@testable import DuesData

@Suite struct LogoRenderingTests {
    /// macOS의 SVG 해석기와 비교한다. 해석기는 `0 01-1.873`처럼 붙여 쓴 호 플래그를 잘못 읽을 때가 있어서
    /// 띄어 쓴 사본을 준다.
    @Test(arguments: ServicePreset.all.filter { $0.glyphURL != nil }.map(\.name))
    func glyphsMatchTheSystemRenderer(name: String) throws {
        let url = try #require(ServicePreset.all.first { $0.name == name }?.glyphURL)
        let source = try String(contentsOf: url, encoding: .utf8)
        let side = 96
        let glyph = try #require(GlyphImage.draw(contentsOf: url, side: side))
        let system = try #require(NSImage(data: Data(separatingArcFlags(source).utf8)))
        let ours = try alphas(side) { $0.draw(glyph, in: $1) }
        let expected = try alphas(side) { context, frame in
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            system.draw(in: frame)
        }
        #expect(expected.contains { $0 > 200 })
        // 가장자리를 부드럽게 하는 방식은 조금 다를 수 있다.
        let wrong = zip(ours, expected).count { abs(Int($0) - Int($1)) > 64 }
        #expect(wrong < side * side / 200, "\(name): \(wrong)")
    }

    @Test(arguments: ["M0 0 L10", "M0 0 X5 5", "0 0", "M0 0 A5 5 0 2 1 9 9", "M0 0 L1 1 5"])
    func brokenPathsAreRejected(data: String) {
        #expect(GlyphImage.path(data) == nil)
    }

    @Test func packedArcFlagsAreReadOneDigitAtATime() throws {
        let packed = try #require(GlyphImage.path("M2 12a10 10 0 1120 0 10 10 0 01-20 0z"))
        #expect(packed.contains(CGPoint(x: 12, y: 12)))
        let bounds = packed.boundingBoxOfPath
        #expect(abs(bounds.minX - 2) < 0.01 && abs(bounds.maxX - 22) < 0.01)
        #expect(abs(bounds.minY - 2) < 0.01 && abs(bounds.maxY - 22) < 0.01)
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

    private func alphas(_ side: Int, _ draw: (CGContext, CGRect) -> Void) throws -> [UInt8] {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        draw(context, CGRect(x: 0, y: 0, width: side, height: side))
        let data = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        return (0..<side * side).map { data[$0 * 4 + 3] }
    }
}
