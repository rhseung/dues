import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// 사용자가 고른 그림을 아이콘으로 쓸 만한 크기로 줄인 것.
public struct IconImage: Sendable {
    // iCloud 기록 하나는 1MB를 넘을 수 없다. 가장 크게 보이는 상세 화면도 132픽셀이면 된다.
    static let longestSide = 256

    public let png: Data
    /// 달력 칸과 상세 화면의 바탕에 쓰는 대표 색.
    public let colorHex: String

    /// 읽을 수 없는 그림이면 `nil`.
    public init?(contentsOf url: URL) {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.longestSide,
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
            let png = Self.png(image), let colorHex = Self.dominantColor(of: image)
        else { return nil }
        self.png = png
        self.colorHex = colorHex
    }

    private static func png(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                data, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// 진한 색일수록 크게 쳐서 평균을 낸다. 그냥 평균을 내면 흰 여백 때문에 색이 흐려진다.
    private static func dominantColor(of image: CGImage) -> String? {
        let side = 32
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                let context = CGContext(
                    data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                    bytesPerRow: side * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard isDrawn else { return nil }
        let pixels = stride(from: 0, to: bytes.count, by: 4).compactMap { index -> [Int]? in
            let alpha = Int(bytes[index + 3])
            guard alpha > 127 else { return nil }
            return (0..<3).map { min(255, Int(bytes[index + $0]) * 255 / alpha) }
        }
        let vivid = average(pixels) { ($0.max() ?? 0) - ($0.min() ?? 0) }
        return (vivid ?? average(pixels) { _ in 1 })?.map { value in
            let digits = String(value, radix: 16, uppercase: true)
            return digits.count == 1 ? "0" + digits : digits
        }.joined()
    }

    private static func average(_ pixels: [[Int]], weight: ([Int]) -> Int) -> [Int]? {
        let weights = pixels.map(weight)
        let total = weights.reduce(0, +)
        guard total > 0 else { return nil }
        return (0..<3).map { part in
            zip(pixels, weights).reduce(0) { $0 + $1.0[part] * $1.1 } / total
        }
    }
}
