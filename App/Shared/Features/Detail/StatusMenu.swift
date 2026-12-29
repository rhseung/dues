import DuesCore
import SwiftUI

struct StatusMenu: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription

    var body: some View {
        let phase = subscription.phase(on: model.today)
        Menu {
            Button(.phaseActive) { setStatus(.active) }
            Button(.phaseCanceled) { setStatus(.canceled(on: model.today)) }
            Button(.phaseArchived) { setStatus(.archived(on: model.today)) }
        } label: {
            HStack(spacing: 8) {
                Circle().fill(phase.color)
                    .frame(width: Metrics.barButton * 0.3, height: Metrics.barButton * 0.3)
                    .frame(width: Metrics.barButton, height: Metrics.barButton)
                    // 메뉴의 이름표 안에서는 유리가 제자리를 벗어나 그려진다.
                    .background(Color.group, in: .circle)
                    .overlay { Circle().strokeBorder(Color.hairline) }
                Text(phase.label).font(.barButton)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: Metrics.barButton * 0.22, weight: .bold))
            }
            .contentShape(.rect)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(.detailStatus(String(localized: phase.label)))
    }

    private func setStatus(_ status: Subscription.Status) {
        model.perform { try $0.setStatus(subscription.id, to: status) }
    }
}
