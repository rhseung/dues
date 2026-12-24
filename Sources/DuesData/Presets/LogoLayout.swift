import CoreGraphics

// 여기의 소수는 그림의 좌표다. 금액을 다루지 않는다.
// swiftlint:disable no_floating_point_money

/// 원 안에서 로고를 그릴 자리. 파일마다 여백과 배경이 달라서 실제로 그려진 부분을 기준으로 크기를 맞춘다.
public struct LogoLayout: Equatable, Sendable {
    /// 지름이 1인 원에서 이미지 전체를 놓을 자리. 왼쪽 위가 원점이고, 여백은 원 밖으로 나갈 수 있다.
    public let frame: CGRect
    /// 로고 파일에 칠해진 바탕색. 원 전체를 이 색으로 채우면 파일의 네모난 바탕이 보이지 않는다.
    public let backgroundHex: String?

    /// `isTemplate`은 색 없이 모양만 쓰는 로고다. 바탕색이 없으므로 불투명한 부분이 모두 그림이다.
    public init?(_ image: CGImage, isTemplate: Bool) {
        guard let pixels = Pixels(image), let shape = pixels.bounds(where: { $0.alpha > 40 }) else {
            return nil
        }
        let edges = isTemplate || !pixels.isTile(shape) ? [] : pixels.edgeColors(of: shape)
        if let background = edges.first, edges.allSatisfy({ $0.distance(to: background) < 24 }),
            let mark = pixels.bounds(where: {
                $0.alpha > 230 && $0.distance(to: background) > 40
            })
        {
            backgroundHex = background.hex
            frame = pixels.frame(placing: mark, scale: Self.scale(for: mark.size))
        } else if !edges.isEmpty, pixels.isFilled(by: shape) {
            // 바탕이 그림이거나 여러 색이면 잘라 낼 수 없어 원에 꽉 채운다.
            backgroundHex = nil
            frame = pixels.frame(placing: shape, scale: 1 / min(shape.width, shape.height))
        } else {
            backgroundHex = nil
            frame = pixels.frame(placing: shape, scale: Self.scale(for: shape.size))
        }
    }

    /// 너비만 맞추면 네모가 원보다 커 보이고, 대각선만 맞추면 네모가 작아 보여서 둘의 가운데를 쓴다.
    private static func scale(for size: CGSize) -> CGFloat {
        let isRoundish = min(size.width, size.height) / max(size.width, size.height) > 0.5
        let reach =
            isRoundish ? hypot(size.width, size.height) / 2 : max(size.width, size.height) / 2
        let side = (size.width * size.height).squareRoot() / 2
        return min(0.33 / (reach * side).squareRoot(), 0.4 / reach)
    }
}

private struct Pixels {
    struct Color {
        let red, green, blue, alpha: Int

        func distance(to other: Color) -> Int {
            max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
        }

        var hex: String {
            [red, green, blue].map { value in
                let digits = String(value, radix: 16, uppercase: true)
                return digits.count == 1 ? "0" + digits : digits
            }.joined()
        }
    }

    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(_ image: CGImage) {
        let longest = 128.0
        let ratio = longest / Double(max(image.width, image.height))
        let width = max(1, Int((Double(image.width) * ratio).rounded()))
        let height = max(1, Int((Double(image.height) * ratio).rounded()))
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard isDrawn else { return nil }
        (self.width, self.height, self.bytes) = (width, height, bytes)
    }

    private func color(_ x: Int, _ y: Int) -> Color {
        let index = (y * width + x) * 4
        return Color(
            red: Int(bytes[index]), green: Int(bytes[index + 1]), blue: Int(bytes[index + 2]),
            alpha: Int(bytes[index + 3]))
    }

    func bounds(where isIncluded: (Color) -> Bool) -> CGRect? {
        var (left, top, right, bottom) = (width, height, -1, -1)
        for y in 0..<height {
            for x in 0..<width where isIncluded(color(x, y)) {
                (left, right) = (min(left, x), max(right, x))
                (top, bottom) = (min(top, y), max(bottom, y))
            }
        }
        guard right >= left else { return nil }
        return CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
    }

    /// 네모나 원으로 채워진 앱 아이콘. 원은 네모의 79%를 채운다.
    func isTile(_ shape: CGRect) -> Bool {
        var filled = 0
        for y in Int(shape.minY)..<Int(shape.maxY) {
            for x in Int(shape.minX)..<Int(shape.maxX) where color(x, y).alpha > 230 { filled += 1 }
        }
        return Double(filled) > Double(shape.width * shape.height) * 0.74
    }

    /// 파일에 여백이 없다.
    func isFilled(by shape: CGRect) -> Bool {
        Int(shape.width) >= width - 4 && Int(shape.height) >= height - 4
    }

    /// 네 변의 가운데 색. 하나라도 비어 있으면 바탕이 없는 그림이다. 모서리는 둥글게 비어 있을 수 있다.
    func edgeColors(of shape: CGRect) -> [Color] {
        let inset = shape.insetBy(dx: shape.width * 0.02, dy: shape.height * 0.02)
        let (midX, midY) = (Int(shape.midX), Int(shape.midY))
        let colors = [
            color(midX, Int(inset.minY)), color(midX, Int(inset.maxY) - 1),
            color(Int(inset.minX), midY), color(Int(inset.maxX) - 1, midY),
        ]
        return colors.allSatisfy { $0.alpha > 230 } ? colors : []
    }

    func frame(placing part: CGRect, scale: CGFloat) -> CGRect {
        CGRect(
            x: 0.5 - part.midX * scale, y: 0.5 - part.midY * scale,
            width: CGFloat(width) * scale, height: CGFloat(height) * scale)
    }
}

// swiftlint:enable no_floating_point_money
