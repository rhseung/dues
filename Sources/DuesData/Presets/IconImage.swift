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

    /// 비슷한 색끼리 묶어 가장 큰 묶음의 평균을 낸다. 전체를 평균 내면 빨강과 파랑이 섞여 그림에 없는 보라가 된다.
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
        return (vividColor(pixels) ?? average(pixels) { _ in 1 })?.map { value in
            let digits = String(value, radix: 16, uppercase: true)
            return digits.count == 1 ? "0" + digits : digits
        }.joined()
    }

    private static let hueGroups = 24

    /// 진한 색일수록 크게 친다. 흰 여백이나 검은 바탕이 넓어도 색이 있는 쪽을 고른다.
    private static func vividColor(_ pixels: [[Int]]) -> [Int]? {
        var sizes = [Int](repeating: 0, count: hueGroups)
        for pixel in pixels { sizes[hueGroup(pixel)] += vividness(pixel) }
        // 경계에 걸친 색이 나뉘지 않도록 양옆 묶음까지 함께 센다. 빨강은 처음과 마지막 묶음에 걸친다.
        func around(_ group: Int) -> [Int] {
            [group + hueGroups - 1, group, group + 1].map { $0 % hueGroups }
        }
        func size(_ group: Int) -> Int { around(group).map { sizes[$0] }.reduce(0, +) }
        // 색이 거의 없는 그림에서 잡티의 색을 고르지 않는다.
        guard let largest = (0..<hueGroups).max(by: { size($0) < size($1) }),
            size(largest) * 50 > pixels.count * 255
        else { return nil }
        let chosen = Set(around(largest))
        return average(pixels.filter { chosen.contains(hueGroup($0)) }, weight: vividness)
    }

    private static func vividness(_ pixel: [Int]) -> Int {
        (pixel.max() ?? 0) - (pixel.min() ?? 0)
    }

    /// 색상환을 `hueGroups`개로 나눈 자리. 0번이 빨강에서 시작한다.
    private static func hueGroup(_ pixel: [Int]) -> Int {
        let range = vividness(pixel)
        guard range > 0 else { return 0 }
        let (red, green, blue) = (pixel[0], pixel[1], pixel[2])
        let (difference, start) =
            switch pixel.max() {
            case red: (green - blue, 0)
            case green: (blue - red, 2)
            default: (red - green, 4)
            }
        let sixth = hueGroups / 6
        return (difference * sixth + range * (start * sixth + hueGroups)) / range % hueGroups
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
