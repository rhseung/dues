import CoreGraphics
import Foundation

// 여기의 소수는 그림의 좌표다. 금액을 다루지 않는다.
// swiftlint:disable no_floating_point_money

/// 앱에 담은 로고 SVG를 그린다. iOS는 파일로 된 SVG를 읽지 못하고, macOS는 붙여 쓴 호 플래그를 잘못 읽는다.
/// Simple Icons의 형식인 24칸 바탕과 `path` 하나만 다룬다.
public enum GlyphImage {
    private static let viewBox: CGFloat = 24

    public static func draw(contentsOf url: URL, side: Int) -> CGImage? {
        guard let svg = try? String(contentsOf: url, encoding: .utf8),
            let data = svg.firstMatch(of: /<path[^>]*\sd="([^"]+)"/)?.1,
            let path = path(String(data)),
            let space = CGColorSpace(name: CGColorSpace.sRGB),
            let context = CGContext(
                data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        // SVG는 왼쪽 위, CoreGraphics는 왼쪽 아래가 원점이다.
        let scale = CGFloat(side) / viewBox
        context.translateBy(x: 0, y: CGFloat(side))
        context.scaleBy(x: scale, y: -scale)
        context.addPath(path)
        context.fillPath()
        return context.makeImage()
    }

    /// 모르는 명령이나 빠진 숫자가 있으면 `nil`.
    static func path(_ data: String) -> CGPath? {
        var pen = Pen()
        var scanner = Scanner(data)
        while let command = scanner.command() {
            guard let count = Pen.argumentCounts[Character(command.lowercased())] else {
                return nil
            }
            var current = command
            repeat {
                guard let values = scanner.numbers(count, isArc: count == 7),
                    pen.draw(current, values)
                else { return nil }
                // 숫자가 더 이어지면 같은 명령을 되풀이한다. 이동 다음은 선이다.
                if current == "M" { current = "L" }
                if current == "m" { current = "l" }
            } while count > 0 && scanner.hasNumber
        }
        return scanner.isAtEnd ? pen.path : nil
    }
}

private struct Scanner {
    private var rest: Substring

    init(_ text: String) { rest = text[...] }

    var isAtEnd: Bool {
        mutating get {
            skipSeparators()
            return rest.isEmpty
        }
    }

    var hasNumber: Bool {
        mutating get {
            skipSeparators()
            return rest.first.map { $0.isNumber || "+-.".contains($0) } ?? false
        }
    }

    mutating func command() -> Character? {
        skipSeparators()
        guard let first = rest.first, first.isLetter else { return nil }
        rest.removeFirst()
        return first
    }

    /// 호의 네 번째와 다섯 번째 값은 한 자리 플래그라서 뒤의 숫자와 붙어 있을 수 있다.
    mutating func numbers(_ count: Int, isArc: Bool) -> [CGFloat]? {
        var values: [CGFloat] = []
        for index in 0..<count {
            skipSeparators()
            let isFlag = isArc && (index == 3 || index == 4)
            let match =
                isFlag
                ? rest.prefixMatch(of: /[01]/)?.output
                : rest.prefixMatch(of: /[-+]?(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][-+]?[0-9]+)?/)?
                    .output
            guard let match, let value = Double(match) else { return nil }
            values.append(CGFloat(value))
            rest = rest[match.endIndex...]
        }
        return values
    }

    private mutating func skipSeparators() {
        rest = rest.drop { $0.isWhitespace || $0 == "," }
    }
}

private struct Pen {
    static let argumentCounts: [Character: Int] = [
        "m": 2, "l": 2, "h": 1, "v": 1, "c": 6, "s": 4, "q": 4, "t": 2, "a": 7, "z": 0,
    ]

    let path = CGMutablePath()
    private var point = CGPoint.zero
    private var start = CGPoint.zero
    /// 바로 앞 곡선의 마지막 조절점. `s`와 `t`가 이 점을 뒤집어 이어 그린다.
    private var control: (kind: Character, point: CGPoint)?

    mutating func draw(_ command: Character, _ values: [CGFloat]) -> Bool {
        let kind = Character(command.lowercased())
        let origin = command.isLowercase ? point : .zero
        // 위치를 나타내는 값은 둘씩 짝을 이룬다. h, v, a는 아래에서 따로 읽는다.
        let points = stride(from: 0, to: values.count - 1, by: 2).map {
            CGPoint(x: origin.x + values[$0], y: origin.y + values[$0 + 1])
        }
        let previous = control
        control = nil
        switch kind {
        case "m":
            point = points[0]
            start = point
            path.move(to: point)
        case "l": line(to: points[0])
        case "h": line(to: CGPoint(x: origin.x + values[0], y: point.y))
        case "v": line(to: CGPoint(x: point.x, y: origin.y + values[0]))
        case "c": curve(points[0], points[1], to: points[2])
        case "s": curve(reflected(previous, after: "c"), points[0], to: points[1])
        case "q": quad(points[0], to: points[1])
        case "t": quad(reflected(previous, after: "q"), to: points[0])
        case "a":
            arc(
                radii: CGSize(width: abs(values[0]), height: abs(values[1])),
                rotation: values[2] * .pi / 180, isLarge: values[3] == 1,
                isPositive: values[4] == 1,
                to: CGPoint(x: origin.x + values[5], y: origin.y + values[6]))
        case "z":
            path.closeSubpath()
            point = start
        default: return false
        }
        return true
    }

    private func reflected(
        _ previous: (kind: Character, point: CGPoint)?, after kind: Character
    ) -> CGPoint {
        guard let previous, previous.kind == kind else { return point }
        return CGPoint(x: 2 * point.x - previous.point.x, y: 2 * point.y - previous.point.y)
    }

    private mutating func line(to end: CGPoint) {
        path.addLine(to: end)
        point = end
    }

    private mutating func curve(_ first: CGPoint, _ second: CGPoint, to end: CGPoint) {
        path.addCurve(to: end, control1: first, control2: second)
        control = ("c", second)
        point = end
    }

    private mutating func quad(_ middle: CGPoint, to end: CGPoint) {
        path.addQuadCurve(to: end, control: middle)
        control = ("q", middle)
        point = end
    }

    /// 두 끝점으로 적힌 호를 중심과 각도로 바꾼다. 식은 SVG 1.1 부록 F.6.5와 F.6.6에 있다.
    private mutating func arc(
        radii: CGSize, rotation: CGFloat, isLarge: Bool, isPositive: Bool, to end: CGPoint
    ) {
        defer { point = end }
        guard radii.width > 0, radii.height > 0, point != end else {
            path.addLine(to: end)
            return
        }
        // 반지름이 1인 원이 되는 좌표로 옮겨서 푼다.
        let flatten = CGAffineTransform(rotationAngle: rotation)
            .scaledBy(x: radii.width, y: radii.height).inverted()
        let (from, to) = (point.applying(flatten), end.applying(flatten))
        let middle = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
        let half = hypot(to.x - from.x, to.y - from.y) / 2
        // 반지름이 모자라면 두 점에 닿을 만큼 키운다.
        let radius = max(1, half)
        let offset = (radius * radius - half * half).squareRoot() * (isLarge == isPositive ? 1 : -1)
        let center = CGPoint(
            x: middle.x + offset * (to.y - from.y) / (2 * half),
            y: middle.y - offset * (to.x - from.x) / (2 * half))
        path.addArc(
            center: center, radius: radius,
            startAngle: atan2(from.y - center.y, from.x - center.x),
            endAngle: atan2(to.y - center.y, to.x - center.x),
            clockwise: !isPositive, transform: flatten.inverted())
    }
}

// swiftlint:enable no_floating_point_money
