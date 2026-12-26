import CoreGraphics

// 여기의 소수는 그림의 좌표다. 금액을 다루지 않는다.
// swiftlint:disable no_floating_point_money

/// 원 안에서 로고를 그릴 자리. 파일마다 여백과 배경이 달라서 실제로 그려진 부분을 기준으로 크기를 맞춘다.
public struct LogoLayout: Equatable, Sendable {
    /// 지름이 1인 원에서 이미지 전체를 놓을 자리. 왼쪽 위가 원점이고, 여백은 원 밖으로 나갈 수 있다.
    public let frame: CGRect
    /// 로고 파일에 칠해진 바탕색. 원 전체를 이 색으로 채우면 파일의 네모난 바탕이 보이지 않는다.
    public let backgroundHex: String?
    /// 이미지에서 그릴 부분. 이미지 전체가 1이고 왼쪽 위가 원점이다.
    /// 바탕을 원 전체에 칠했으면 가장자리를 뺀다. 가장자리 색이 조금만 달라도 네모난 선이 보인다.
    public let visible: CGRect

    /// `isTemplate`은 색 없이 모양만 쓰는 로고다. 바탕색이 없으므로 불투명한 부분이 모두 그림이다.
    public init?(_ image: CGImage, isTemplate: Bool) {
        guard let pixels = Pixels(image), let shape = pixels.mark(where: { $0.alpha > 40 }) else {
            return nil
        }
        let bounds = shape.bounds
        let edges = isTemplate || !pixels.isTile(bounds) ? [] : pixels.edgeColors(of: bounds)
        if let background = edges.first, edges.allSatisfy({ $0.distance(to: background) < 24 }),
            let mark = pixels.mark(where: {
                $0.alpha > 230 && $0.distance(to: background) > 40
            })
        {
            backgroundHex = background.hex
            frame = pixels.frame(centering: mark.center, scale: mark.scale)
            visible = pixels.unit(Self.middle(between: mark.bounds, and: bounds))
        } else if !edges.isEmpty, pixels.isFilled(by: bounds) {
            // 바탕이 그림이거나 여러 색이면 잘라 낼 수 없어 원에 꽉 채운다.
            backgroundHex = nil
            frame = pixels.frame(
                centering: CGPoint(x: bounds.midX, y: bounds.midY),
                scale: 1 / min(bounds.width, bounds.height))
            visible = CGRect(x: 0, y: 0, width: 1, height: 1)
        } else {
            backgroundHex = nil
            frame = pixels.frame(centering: shape.center, scale: shape.scale)
            visible = CGRect(x: 0, y: 0, width: 1, height: 1)
        }
    }

    private static func middle(between inner: CGRect, and outer: CGRect) -> CGRect {
        let (left, top) = ((inner.minX + outer.minX) / 2, (inner.minY + outer.minY) / 2)
        return CGRect(
            x: left, y: top, width: (inner.maxX + outer.maxX) / 2 - left,
            height: (inner.maxY + outer.maxY) / 2 - top)
    }
}

/// 로고에서 실제로 그려진 부분.
private struct Mark {
    let bounds: CGRect
    /// 눈에 보이는 중심. 상자의 중심에 맞추면 삼각형이나 한쪽이 무거운 로고가 치우쳐 보인다.
    let center: CGPoint
    let scale: CGFloat

    /// `outline`은 줄마다 가장 왼쪽과 오른쪽 점이고, `weight`는 칠해진 점의 평균 위치다.
    init?(outline: [CGPoint], weight: CGPoint) {
        let (xs, ys) = (outline.map(\.x), outline.map(\.y))
        guard let left = xs.min(), let right = xs.max(), let top = ys.min(), let bottom = ys.max()
        else { return nil }
        bounds = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        let middle = CGPoint(x: bounds.midX, y: bounds.midY)
        let hull = Self.hull(of: outline)
        let circle = Self.enclosingCenter(of: hull, from: middle)
        let reach = Self.reach(of: hull, from: circle)
        let (area, balance) = Self.centroid(of: hull)
        if Self.isRound(hull, center: circle, radius: reach) {
            // NordVPN처럼 아래가 잘린 원은 원의 중심이 배지의 중심과 어긋나면 바로 눈에 띈다.
            center = circle
        } else if area > bounds.width * bounds.height * 0.93 {
            // 네모난 로고는 안쪽 무늬가 한쪽으로 쏠려도 테두리가 가운데 있어야 한다.
            center = middle
        } else {
            center = CGPoint(x: (balance.x + weight.x) / 2, y: (balance.y + weight.y) / 2)
        }
        // 너비만 맞추면 네모가 원보다 커 보이고, 가장 먼 점만 맞추면 네모가 작아 보여서 둘의 가운데를 쓴다.
        let side = (bounds.width * bounds.height).squareRoot() / 2
        let size = min(reach, Self.reach(of: outline, from: middle))
        scale = min(
            0.31 / (size * side).squareRoot(), 0.4 / size,
            0.43 / Self.reach(of: outline, from: center))
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    private static func reach(of outline: [CGPoint], from center: CGPoint) -> CGFloat {
        outline.map { distance($0, center) }.max() ?? 0
    }

    /// 그림을 모두 담는 가장 작은 원의 중심. 가장 먼 점 쪽으로 점점 조금씩 옮기면 가까워진다.
    private static func enclosingCenter(of outline: [CGPoint], from start: CGPoint) -> CGPoint {
        var center = start
        for step in 1...400 {
            guard
                let farthest = outline.max(by: { distance($0, center) < distance($1, center) })
            else { break }
            center.x += (farthest.x - center.x) / CGFloat(step + 1)
            center.y += (farthest.y - center.y) / CGFloat(step + 1)
        }
        return center
    }

    /// 로고를 고무줄로 감쌌을 때 생기는 도형.
    private static func hull(of outline: [CGPoint]) -> [CGPoint] {
        func chain(_ points: [CGPoint]) -> [CGPoint] {
            var result: [CGPoint] = []
            for point in points {
                while result.count > 1,
                    cross(result[result.count - 2], result[result.count - 1], point) <= 0
                {
                    result.removeLast()
                }
                result.append(point)
            }
            return result.dropLast()
        }
        let sorted = outline.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        return chain(sorted) + chain(sorted.reversed())
    }

    /// 꼭짓점만 보면 삼각형도 원 위에 있으므로 둘레의 길이로 잰다.
    private static func isRound(_ hull: [CGPoint], center: CGPoint, radius: CGFloat) -> Bool {
        var (onCircle, total): (CGFloat, CGFloat) = (0, 0)
        for (a, b) in zip(hull, hull.dropFirst() + hull.prefix(1)) {
            let length = distance(a, b)
            let middle = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
            total += length
            if distance(middle, center) > radius * 0.95 { onCircle += length }
        }
        return onCircle > total * 0.7
    }

    private static func centroid(of hull: [CGPoint]) -> (area: CGFloat, center: CGPoint) {
        let origin = hull[0]
        var (doubled, x, y): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        for (a, b) in zip(hull.dropFirst(), hull.dropFirst(2)) {
            let part = cross(origin, a, b)
            doubled += part
            x += part * (origin.x + a.x + b.x) / 3
            y += part * (origin.y + a.y + b.y) / 3
        }
        return (doubled / 2, CGPoint(x: x / doubled, y: y / doubled))
    }

    private static func cross(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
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

    func mark(where isIncluded: (Color) -> Bool) -> Mark? {
        var outline: [CGPoint] = []
        var (sumX, sumY, count): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        for y in 0..<height {
            let filled = (0..<width).filter { isIncluded(color($0, y)) }
            guard let left = filled.first, let right = filled.last else { continue }
            for x in [left, right + 1] {
                outline += [CGPoint(x: x, y: y), CGPoint(x: x, y: y + 1)]
            }
            sumX += filled.reduce(0) { $0 + CGFloat($1) + 0.5 }
            sumY += CGFloat(filled.count) * (CGFloat(y) + 0.5)
            count += CGFloat(filled.count)
        }
        guard count > 0 else { return nil }
        return Mark(outline: outline, weight: CGPoint(x: sumX / count, y: sumY / count))
    }

    /// 네모나 원으로 채워진 앱 아이콘. 원은 네모의 79%를 채운다.
    /// YouTube처럼 가로로 긴 도형은 바탕이 아니라 로고 자체다.
    func isTile(_ shape: CGRect) -> Bool {
        let (short, long) = (min(shape.width, shape.height), max(shape.width, shape.height))
        guard long <= short * 1.15 else { return false }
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

    func unit(_ rect: CGRect) -> CGRect {
        CGRect(
            x: rect.minX / CGFloat(width), y: rect.minY / CGFloat(height),
            width: rect.width / CGFloat(width), height: rect.height / CGFloat(height))
    }

    func frame(centering center: CGPoint, scale: CGFloat) -> CGRect {
        CGRect(
            x: 0.5 - center.x * scale, y: 0.5 - center.y * scale,
            width: CGFloat(width) * scale, height: CGFloat(height) * scale)
    }
}

// swiftlint:enable no_floating_point_money
