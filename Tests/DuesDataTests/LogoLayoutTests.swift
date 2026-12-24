import CoreGraphics
import DuesData
import Testing

@Suite struct LogoLayoutTests {
    private let red = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
    private let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

    @Test func paddingInTheFileDoesNotChangeTheMarkSize() throws {
        let tight = CGRect(x: 0, y: 0, width: 200, height: 200)
        let padded = CGRect(x: 70, y: 30, width: 60, height: 60)
        let first = try mark(tight, in: layout { $0.fillEllipse(in: tight) })
        let second = try mark(padded, in: layout { $0.fillEllipse(in: padded) })
        #expect(abs(first.width - second.width) < 0.02)
        #expect(abs(second.midX - 0.5) < 0.01)
        #expect(abs(second.midY - 0.5) < 0.01)
    }

    @Test func squaresAreDrawnSmallerThanCircles() throws {
        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        let square = try mark(rect, in: layout { $0.fill(rect) })
        #expect(square.width < 0.6)
        #expect(hypot(square.width, square.height) < 0.9)
    }

    @Test func evenBackgroundFillsTheCircle() throws {
        let inner = CGRect(x: 80, y: 80, width: 40, height: 40)
        let result = try layout(isTemplate: false) { context in
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            context.setFillColor(blue)
            context.fill(inner)
        }
        #expect(result.backgroundHex == "FF0000")
        let alone = try mark(inner, in: layout { $0.fill(inner) })
        #expect(abs(mark(inner, in: result).width - alone.width) < 0.02)
    }

    @Test func pictureBackgroundCoversTheCircle() throws {
        let result = try layout(isTemplate: false) { context in
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
            context.setFillColor(blue)
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 100))
        }
        #expect(result.backgroundHex == nil)
        #expect(result.frame == CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    @Test func pictureWithPaddingIsNotCropped() throws {
        let whole = CGRect(x: 20, y: 40, width: 160, height: 120)
        let result = try layout(isTemplate: false) { context in
            context.fill(whole)
            context.setFillColor(blue)
            context.fill(CGRect(x: 20, y: 40, width: 160, height: 60))
        }
        #expect(mark(whole, in: result).width < 0.8)
    }

    private func mark(_ part: CGRect, in layout: LogoLayout) -> CGRect {
        let frame = layout.frame
        // CGContext의 원점은 왼쪽 아래다.
        return CGRect(
            x: frame.minX + part.minX / 200 * frame.width,
            y: frame.minY + (200 - part.maxY) / 200 * frame.height,
            width: part.width / 200 * frame.width, height: part.height / 200 * frame.height)
    }

    private func layout(
        isTemplate: Bool = true, _ draw: (CGContext) -> Void
    ) throws -> LogoLayout {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: nil, width: 200, height: 200, bitsPerComponent: 8, bytesPerRow: 0,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red)
        draw(context)
        let image = try #require(context.makeImage())
        return try #require(LogoLayout(image, isTemplate: isTemplate))
    }
}
