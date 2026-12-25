import DuesData
import SwiftUI

/// 결제 수단 한 장. 크기는 폭 340을 기준으로 적고 실제 폭에 맞춰 줄인다.
struct PaymentCard: View {
    static let size = CGSize(width: 340, height: 214)
    static let unit = Metrics.paymentCard / size.width

    let method: PaymentMethod
    let subscriptions: [Subscription]
    let amount: String?

    private let unit = Self.unit

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12 * unit) {
                Text(method.name).font(.system(size: 17 * unit, weight: .semibold))
                Spacer(minLength: 0)
                if let last4 = method.last4 {
                    Text("•••• \(last4)")
                        .font(.system(size: 16 * unit, weight: .medium, design: .rounded))
                        .layoutPriority(1)
                }
            }
            .frame(height: 22 * unit)
            chip.padding(.top, 34 * unit)
            Spacer(minLength: 0)
            HStack(spacing: 6 * unit) {
                ForEach(subscriptions.prefix(4)) {
                    ServiceIconView(icon: $0.icon, name: $0.name, size: 28 * unit)
                }
                if subscriptions.count > 4 {
                    Text("+\(subscriptions.count - 4)")
                        .font(.system(size: 14 * unit, weight: .medium, design: .rounded))
                }
                Spacer(minLength: 0)
                if let amount {
                    Text("월 \(amount)")
                        .font(.system(size: 22 * unit, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(height: 28 * unit)
        }
        .lineLimit(1)
        .foregroundStyle(PlatformColor(hex: method.colorHex).readableForeground)
        .padding(.horizontal, 20 * unit)
        .padding(.vertical, 18 * unit)
        .frame(width: Self.size.width * unit, height: Self.size.height * unit)
        .background { PaymentCardFace(colorHex: method.colorHex, pattern: method.pattern) }
        .clipShape(.rect(cornerRadius: 16 * unit))
    }

    private var chip: some View {
        RoundedRectangle(cornerRadius: 6 * unit)
            .fill(.primary.opacity(0.16))
            .overlay {
                RoundedRectangle(cornerRadius: 6 * unit)
                    .strokeBorder(.primary.opacity(0.3), lineWidth: 1)
                RoundedRectangle(cornerRadius: 4 * unit)
                    .strokeBorder(.primary.opacity(0.3), lineWidth: 1)
                    .padding(.horizontal, 12 * unit)
                    .padding(.vertical, 8 * unit)
                HStack {
                    line.frame(width: 12 * unit)
                    Spacer()
                    line.frame(width: 12 * unit)
                }
            }
            .frame(width: 40 * unit, height: 30 * unit)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
    }

    private var line: some View { Rectangle().fill(.primary.opacity(0.3)).frame(height: 1) }
}

/// 카드의 바탕색과 무늬.
struct PaymentCardFace: View {
    let colorHex: String
    let pattern: PaymentMethod.Pattern
    /// 작은 미리 보기에서는 선이 사라지지 않게 진하고 굵게 그린다.
    var isPreview = false

    var body: some View {
        let ink = PlatformColor(hex: colorHex).readableForeground
        Color(hex: colorHex).overlay {
            Canvas { context, size in
                let scale = max(
                    size.width / PaymentCard.size.width, size.height / PaymentCard.size.height)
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
    var label: String {
        switch self {
        case .waves: "물결"
        case .arcs: "원호"
        case .stripes: "사선"
        case .moon: "달"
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
