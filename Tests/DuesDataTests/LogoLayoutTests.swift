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

    /// NordVPN처럼 아래가 잘린 원은 상자가 아니라 원의 중심이 가운데에 와야 한다.
    @Test func cutCircleStaysConcentric() throws {
        let circle = CGRect(x: 20, y: 20, width: 160, height: 160)
        let result = try layout { context in
            context.clip(to: CGRect(x: 0, y: 60, width: 200, height: 140))
            context.fillEllipse(in: circle)
        }
        let placed = mark(circle, in: result)
        #expect(abs(placed.midX - 0.5) < 0.01)
        #expect(abs(placed.midY - 0.5) < 0.01)
    }

    /// 재생 버튼 같은 삼각형은 상자가 아니라 무게 중심이 가운데에 와야 한다.
    @Test func trianglesAreCenteredOnTheirWeight() throws {
        let result = try layout { context in
            context.move(to: CGPoint(x: 40, y: 20))
            context.addLine(to: CGPoint(x: 40, y: 180))
            context.addLine(to: CGPoint(x: 160, y: 100))
            context.fillPath()
        }
        let weight = mark(CGRect(x: 80, y: 100, width: 0, height: 0), in: result)
        #expect(abs(weight.midX - 0.5) < 0.01)
        #expect(abs(weight.midY - 0.5) < 0.01)
    }

    @Test func squaresStayCenteredWhenTheirPatternIsUneven() throws {
        let square = CGRect(x: 20, y: 20, width: 160, height: 160)
        let result = try layout { context in
            context.fill(square)
            context.clear(CGRect(x: 40, y: 60, width: 50, height: 80))
        }
        #expect(abs(mark(square, in: result).midX - 0.5) < 0.01)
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
        // 바탕의 가장자리는 그리지 않는다.
        #expect(abs(result.visible.minX - 0.2) < 0.02 && abs(result.visible.maxY - 0.8) < 0.02)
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

    /// YouTube의 빨간 재생 버튼은 바탕이 아니라 로고다.
    @Test func wideLogoIsNotABackground() throws {
        let whole = CGRect(x: 0, y: 30, width: 200, height: 140)
        let result = try layout(isTemplate: false) { context in
            context.fill(whole)
            context.setFillColor(blue)
            context.fill(CGRect(x: 80, y: 80, width: 40, height: 40))
        }
        #expect(result.backgroundHex == nil)
        #expect(mark(whole, in: result).width < 0.9)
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
