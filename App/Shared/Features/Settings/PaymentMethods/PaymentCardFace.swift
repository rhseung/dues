import DuesCore
import SwiftUI

/// 카드의 바탕색과 무늬.
struct PaymentCardFace: View {
    /// 무늬를 그리는 좌표의 크기.
    static let size = CGSize(width: 340, height: 214)

    let colorHex: String
    let pattern: PaymentMethod.Pattern
    /// 작은 미리 보기에서는 선이 사라지지 않게 진하고 굵게 그린다.
    var isPreview = false

    var body: some View {
        let ink = PlatformColor(hex: colorHex).readableForeground
        Color(hex: colorHex).overlay {
            Canvas { context, size in
                let scale = max(
                    size.width / Self.size.width, size.height / Self.size.height)
                context.scaleBy(x: scale, y: scale)
                for shape in pattern.shapes {
                    let color = ink.opacity(shape.opacity * (isPreview ? 2.5 : 1))
                    if shape.isLine {
                        context.stroke(
                            shape.path, with: .color(color), lineWidth: isPreview ? 7 : 1.5)
                    } else {
                        context.fill(shape.path, with: .color(color))
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct PatternShape {
    let path: Path
    let opacity: Double
    var isLine = false
}

extension PaymentMethod.Pattern {
    var label: LocalizedStringResource {
        switch self {
        case .waves: .patternWaves
        case .arcs: .patternArcs
        case .stripes: .patternStripes
        case .moon: .patternMoon
        }
    }

    fileprivate var shapes: [PatternShape] {
        switch self {
        case .waves:
            stride(from: 20.0, through: 196, by: 22).map { y in
                let points = stride(from: -10.0, through: 350, by: 6).map { x in
                    CGPoint(x: x, y: y + 18 * sin(x / 52 + y / 70))
                }
                return PatternShape(
                    path: Path { $0.addLines(points) }, opacity: 0.17, isLine: true)
            }
        case .arcs:
            stride(from: 50.0, through: 260, by: 30).map {
                PatternShape(path: Self.circle(330, 206, $0), opacity: 0.17, isLine: true)
            }
        case .stripes:
            [(120.0, 0.1), (190, 0.16), (260, 0.1)].map { x, opacity in
                let path = Path {
                    $0.addLines([
                        CGPoint(x: x, y: 214), CGPoint(x: x + 124, y: 0),
                        CGPoint(x: x + 166, y: 0), CGPoint(x: x + 42, y: 214),
                    ])
                    $0.closeSubpath()
                }
                return PatternShape(path: path, opacity: opacity)
            }
        case .moon:
            [
                PatternShape(path: Self.circle(262, 150, 128), opacity: 0.1),
                PatternShape(path: Self.circle(306, 176, 84), opacity: 0.12),
            ]
        }
    }

    private static func circle(_ x: Double, _ y: Double, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }
}
