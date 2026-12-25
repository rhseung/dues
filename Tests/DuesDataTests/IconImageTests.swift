import AppKit
import DuesData
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@Suite struct IconImageTests {
    @Test func largePhotosAreShrunkAndKeepTheirVividColor() throws {
        // 흰 바탕의 왼쪽 4분의 1만 빨갛다.
        let file = try save(width: 1_200, height: 800) { context in
            context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: 1_200, height: 800))
            context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 800))
        }
        let icon = try #require(IconImage(data: try Data(contentsOf: file)))
        let source = try #require(CGImageSourceCreateWithData(icon.png as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(max(image.width, image.height) == 256)
        #expect(icon.colorHex.hasPrefix("F"))
        let green = try #require(Int(icon.colorHex.dropFirst(2).prefix(2), radix: 16))
        #expect(green < 0x20)
    }

    @Test func photosWithTwoColorsKeepTheLargerOneInsteadOfMixingThem() throws {
        let color = try color(ofStripes: [("FF0000", 4), ("0000FF", 6)])
        #expect(color.red < 0x20)
        #expect(color.blue > 0xE0)
    }

    @Test func redsOnBothSidesOfTheHueCircleCountAsOneColor() throws {
        let color = try color(ofStripes: [("FF0020", 3), ("0000FF", 4), ("FF2000", 3)])
        #expect(color.red > 0xE0)
        #expect(color.blue < 0x30)
    }

    @Test func photosWithAlmostNoColorStayGray() throws {
        let color = try color(ofStripes: [("202020", 50), ("E0E0E0", 49), ("6A5A5A", 1)])
        #expect(abs(color.red - color.blue) < 8)
    }

    @Test func netflixLogoIsRedDespiteItsBlackBackground() throws {
        let netflix = try #require(ServicePreset.matching("Netflix"))
        let url = try #require(netflix.glyphURL)
        let glyph = try #require(NSImage(contentsOf: url))
        let file = try save(width: 400, height: 400) { context in
            let whole = CGRect(x: 0, y: 0, width: 400, height: 400)
            context.setFillColor(Self.color(netflix.colorHex))
            context.fill(whole)
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            glyph.draw(in: whole.insetBy(dx: 100, dy: 100))
            context.setBlendMode(.sourceIn)
            context.setFillColor(Self.color(netflix.glyphColorHex ?? ""))
            context.fill(whole)
            context.endTransparencyLayer()
        }
        let color = try parts(of: file)
        #expect(color.red > 0xB0)
        #expect(color.green < 0x30)
        #expect(color.blue < 0x30)
    }

    @Test func filesThatAreNotImagesAreRejected() throws {
        let file = temporaryDirectory().appendingPathExtension("png")
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("그림이 아님".utf8).write(to: file)
        #expect(IconImage(data: try Data(contentsOf: file)) == nil)
    }

    private func color(
        ofStripes stripes: [(hex: String, width: Int)]
    ) throws -> (red: Int, green: Int, blue: Int) {
        let total = stripes.map(\.width).reduce(0, +)
        return try parts(
            of: save(width: total * 100, height: 1_000) { context in
                var x = 0
                for stripe in stripes {
                    context.setFillColor(Self.color(stripe.hex))
                    context.fill(CGRect(x: x, y: 0, width: stripe.width * 100, height: 1_000))
                    x += stripe.width * 100
                }
            })
    }

    private func parts(of file: URL) throws -> (red: Int, green: Int, blue: Int) {
        let hex = try #require(IconImage(data: try Data(contentsOf: file))?.colorHex)
        let value = try #require(Int(hex, radix: 16))
        return (value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF)
    }

    private static func color(_ hex: String) -> CGColor {
        let value = Int(hex, radix: 16) ?? 0
        return CGColor(
            srgbRed: CGFloat(value >> 16 & 0xFF) / 255, green: CGFloat(value >> 8 & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }

    private func save(width: Int, height: Int, _ draw: (CGContext) -> Void) throws -> URL {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        draw(context)
        let image = try #require(context.makeImage())
        let file = temporaryDirectory().appendingPathExtension("png")
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let destination = try #require(
            CGImageDestinationCreateWithURL(
                file as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
        return file
    }
}
