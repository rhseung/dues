import CoreGraphics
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

    @Test func filesThatAreNotImagesAreRejected() throws {
        let file = temporaryDirectory().appendingPathExtension("png")
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("그림이 아님".utf8).write(to: file)
        #expect(IconImage(data: try Data(contentsOf: file)) == nil)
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
