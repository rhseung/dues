import DuesCore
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
                Text(.paymentMethodsMonthly(amount))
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
