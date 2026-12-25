import DuesData
import SwiftUI

/// 겹쳐 놓은 카드. 맨 앞 카드가 아래에 놓이고 뒤 카드는 이름 줄만 위로 보인다.
struct PaymentCardDeck<Card: View>: View {
    /// 앞에 있는 카드부터.
    let ids: [UUID]
    let select: (UUID) -> Void
    @ViewBuilder let card: (UUID) -> Card

    var body: some View {
        ZStack(alignment: .top) {
            // 순서가 바뀌어도 같은 카드가 움직이게 id로 구분한다.
            ForEach(Array(ids.enumerated()), id: \.element) { depth, id in
                TiltingCard(isFront: depth == 0, action: { select(id) }, content: { card(id) })
                    .offset(y: offset(at: depth))
                    .zIndex(Double(-depth))
                    .transition(.offset(y: 24).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height, alignment: .top)
    }

    static var height: CGFloat { (PaymentCard.size.height + slack) * PaymentCard.unit }

    /// 카드가 몇 장이어도 묶음의 높이는 같다. 남는 자리는 위아래로 나눈다.
    private static var slack: CGFloat { 100 }

    private func offset(at depth: Int) -> CGFloat {
        let spread = Self.spread(ids.count - 1)
        return ((Self.slack - spread) / 2 + spread - Self.spread(depth)) * PaymentCard.unit
    }

    /// 맨 앞 카드에서 `depth`번째 뒤 카드까지의 거리. 셋째부터는 끝만 살짝 보인다.
    private static func spread(_ depth: Int) -> CGFloat {
        depth <= 2 ? 42 * CGFloat(depth) : 84 + min(16, 8 * CGFloat(depth - 2))
    }
}

/// 마우스를 따라 기울고 빛이 움직이는 카드. 맨 앞 카드만 기운다.
private struct TiltingCard<Content: View>: View {
    let isFront: Bool
    let action: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pointer: UnitPoint?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16 * PaymentCard.unit)
        let point = isFront && !reduceMotion ? pointer : nil
        Button(action: action) {
            content
                .overlay {
                    RadialGradient(
                        colors: [.white.opacity(point == nil ? 0.14 : 0.26), .clear],
                        center: point ?? UnitPoint(x: 0.5, y: -0.4), startRadius: 0,
                        endRadius: 180 * PaymentCard.unit / 0.74
                    )
                    .clipShape(shape)
                }
                .overlay { shape.strokeBorder(.white.opacity(0.18)) }
                .background { shape.fill(.black).shadow(color: .black.opacity(0.3), radius: 8, y: 5) }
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
        // 기운 카드가 아니라 제자리의 틀에서 재야 가장자리에서 떨리지 않는다.
        .onContinuousHover { phase in
            withAnimation(.smooth(duration: 0.25)) {
                switch phase {
                case .active(let location):
                    let size = PaymentCard.size
                    pointer = UnitPoint(
                        x: location.x / (size.width * PaymentCard.unit),
                        y: location.y / (size.height * PaymentCard.unit))
                case .ended: pointer = nil
                }
            }
        }
        .accessibilityAddTraits(isFront ? .isSelected : [])
    }
}

// 기본 스타일은 누르는 동안 카드 전체를 흐리게 해서 뒤 카드가 비친다.
private struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}
