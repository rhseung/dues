import CoreGraphics
import DuesData
import Testing

@Suite struct LogoBackgroundTests {
    /// icloud.com의 아이콘은 바탕이 FFFFFF에서 F5F5F6으로 어두워지고 왼쪽 끝은 EAEAEA다.
    @Test func nearlyEqualColorsBecomeTheBackground() throws {
        let result = try pixels([[234, 234, 234, 255], [245, 245, 246, 255], [0, 122, 255, 255]])
        #expect(result == [[255, 255, 255, 255], [255, 255, 255, 255], [0, 122, 255, 255]])
    }

    @Test func transparentCornersStayTransparent() throws {
        let result = try pixels([[0, 0, 0, 0], [120, 120, 120, 128]])
        #expect(result == [[0, 0, 0, 0], [128, 128, 128, 128]])
    }

    /// 색은 투명도가 곱해진 값이다.
    private func pixels(_ colors: [[UInt8]]) throws -> [[UInt8]] {
        let source = try context(width: colors.count)
        let input = try #require(source.data).assumingMemoryBound(to: UInt8.self)
        for (index, byte) in colors.joined().enumerated() { input[index] = byte }
        let image = try #require(source.makeImage())
        let flat = try #require(LogoBackground.flatten(image, to: "FFFFFF"))
        let target = try context(width: colors.count)
        target.draw(flat, in: CGRect(x: 0, y: 0, width: colors.count, height: 1))
        let output = try #require(target.data).assumingMemoryBound(to: UInt8.self)
        return colors.indices.map { index in (0..<4).map { output[index * 4 + $0] } }
    }

    private func context(width: Int) throws -> CGContext {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        return try #require(
            CGContext(
                data: nil, width: width, height: 1, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    }
}
