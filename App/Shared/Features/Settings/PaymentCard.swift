import DuesData
import SwiftUI

/// 결제 수단 한 장. 누르면 고르고, 마우스를 올리면 기운다.
struct PaymentCard: View {
    static let radius: CGFloat = 10

    let method: PaymentMethod
    let subscriptions: [Subscription]
    let amount: String?
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pointer: UnitPoint?
    @State private var size = CGSize.zero

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius)
        let point = reduceMotion ? nil : pointer
        Button(action: action) {
            face
                .overlay { shine(at: point) }
                .clipShape(shape)
                .overlay { shape.strokeBorder(.white.opacity(0.18)) }
                .background {
                    // 검은 도형으로 그림자를 만들면 밝은 카드의 모서리에 검은 테가 비친다.
                    shape.fill(Color(hex: method.colorHex))
                        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                }
                .rotation3DEffect(
                    .degrees(((point?.x ?? 0.5) - 0.5) * 14), axis: (x: 0, y: 1, z: 0),
                    perspective: 0.5
                )
                .rotation3DEffect(
                    .degrees((0.5 - (point?.y ?? 0.5)) * 11), axis: (x: 1, y: 0, z: 0),
                    perspective: 0.5)
        }
        .buttonStyle(CardButtonStyle())
        .contentShape(shape)
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: Self.radius + 5)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .padding(-5)
            }
        }
        .onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
        // 기운 카드가 아니라 제자리의 틀에서 재야 가장자리에서 떨리지 않는다.
        .onContinuousHover { phase in
            withAnimation(.smooth(duration: 0.25)) {
                switch phase {
                case .active(let location) where size.width > 0:
                    pointer = UnitPoint(x: location.x / size.width, y: location.y / size.height)
                default: pointer = nil
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var face: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(method.name).font(.panelNote.weight(.semibold))
                Spacer(minLength: 0)
                if let last4 = method.last4 {
                    Text("•••• \(last4)")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .fixedSize()
                }
            }
            Spacer(minLength: 0)
            // 금액이 길면 로고를 줄인다.
            ViewThatFits(in: .horizontal) {
                ForEach([3, 2, 1], id: \.self) { summary(logos: $0) }
            }
        }
        .lineLimit(1)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(PlatformColor(hex: method.colorHex).readableForeground)
        .background { PaymentCardFace(colorHex: method.colorHex, pattern: method.pattern) }
        .aspectRatio(PaymentCardFace.size.width / PaymentCardFace.size.height, contentMode: .fit)
    }

    private func summary(logos: Int) -> some View {
        HStack(spacing: 4) {
            HStack(spacing: -4) {
                ForEach(subscriptions.prefix(logos)) {
                    ServiceIconView(icon: $0.icon, name: $0.name, size: 18)
                }
            }
            if subscriptions.count > logos {
                Text("+\(subscriptions.count - logos)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
            }
            Spacer(minLength: 4)
            if let amount {
                Text("월 \(amount)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(height: 18)
    }

    private func shine(at point: UnitPoint?) -> some View {
        RadialGradient(
            colors: [.white.opacity(point == nil ? 0.14 : 0.26), .clear],
            center: point ?? UnitPoint(x: 0.5, y: -0.4), startRadius: 0,
            endRadius: max(size.width, 1) * 0.7)
    }
}

// 기본 스타일은 누르는 동안 카드 전체를 흐리게 한다.
private struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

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
