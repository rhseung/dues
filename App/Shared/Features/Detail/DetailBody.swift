import DuesData
import SwiftUI

struct DetailBody: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        VStack(spacing: 10) {
            title
            facts
            groups
            if !subscription.notes.isEmpty { notes }
        }
    }

    private var title: some View {
        VStack(spacing: 2) {
            ServiceIconView(
                icon: subscription.icon, name: subscription.name, size: Metrics.detailIcon
            )
            .padding(.bottom, 10)
            Text(subscription.name).font(.detailTitle)
                .multilineTextAlignment(.center)
            Text(subscription.cycle.label).font(.panelNote).foregroundStyle(.secondary)
        }
        .padding(.bottom, 10)
    }

    private var facts: some View {
        let share = subscription.share(on: model.today)
        let next = subscription.nextCharge(from: model.today)
        let spent = model.calculator(for: [subscription])
            .spent(on: subscription, through: model.today)
        return GroupPanel(radius: Metrics.detailRadius) {
            PanelRow(label: "금액") {
                Button {
                    sheet = .priceHistory(subscription.id)
                } label: {
                    HStack(spacing: 6) {
                        Text(model.text(subscription.prices.price(on: model.today)))
                            .fontWeight(.semibold).fontDesign(.rounded)
                        Image(systemName: "clock.arrow.circlepath").foregroundStyle(.secondary)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("가격 기록 보기")
                .accessibilityHint("가격 기록 보기")
            }
            if subscription.people > 1 {
                PanelRow(label: "내 부담 (\(subscription.people)명)") {
                    Text(model.text(share)).fontWeight(.semibold).fontDesign(.rounded)
                }
            }
            if let converted = model.convertedText(share) {
                PanelRow(label: "환산 금액") {
                    Text(converted).fontDesign(.rounded)
                        .help("마지막으로 받은 환율로 계산했어요")
                }
            }
            PanelRow(label: nextLabel) {
                Text(
                    next.map { "\($0.day.longText) (\($0.day.relativeText(from: model.today)))" }
                        ?? "없음")
            }
            PanelRow(label: "총 지출") {
                Text(model.text(spent.money)).fontWeight(.semibold).fontDesign(.rounded)
            }
            PanelRow(label: "알림") { Text(subscription.reminder.label) }
        }
    }

    private var nextLabel: String {
        subscription.phase(on: model.today) == .trial ? "체험 종료와 첫 결제" : "다음 결제"
    }

    private var groups: some View {
        GroupPanel(radius: Metrics.detailRadius) {
            PanelRow(label: "카테고리", icon: "tag") {
                if let category = model.library.category(subscription.categoryID) {
                    Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                    Text(category.name)
                } else {
                    Text("없음")
                }
            }
            PanelRow(label: "목록", icon: "list.bullet") {
                Text(model.library.list(subscription.listID)?.name ?? "없음")
            }
            if let method = model.library.paymentMethod(subscription.paymentMethodID) {
                PanelRow(label: "결제 수단", icon: "creditcard") { Text(method.label) }
            }
        }
    }

    private var notes: some View {
        Text(subscription.notes)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.card)
            .padding(.vertical, 12)
            .panelBackground(radius: Metrics.detailRadius)
    }
}

struct DetailBackground: View {
    let subscription: Subscription

    var body: some View {
        EllipticalGradient(
            colors: [subscription.accent.opacity(0.28), .clear],
            center: .top, endRadiusFraction: 0.7)
    }
}

struct StatusMenu<Label: View>: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?
    @ViewBuilder let label: (Subscription.Phase) -> Label
    @State private var isConfirmingDelete = false

    var body: some View {
        let phase = subscription.phase(on: model.today)
        Menu {
            Button("활성") { setStatus(.active) }
            Button("해지됨") { setStatus(.canceled(on: model.today)) }
            Button("보관됨") { setStatus(.archived(on: model.today)) }
            Divider()
            Button("삭제…", role: .destructive) { isConfirmingDelete = true }
        } label: {
            label(phase)
        }
        .menuStyle(.button)
        .fixedSize()
        .accessibilityLabel("상태: \(phase.label)")
        .confirmationDialog("\(subscription.name) 구독을 지울까요?", isPresented: $isConfirmingDelete) {
            Button("영구 삭제", role: .destructive) {
                if model.perform({ try $0.delete(subscription.id) }) != nil { sheet = nil }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("지출 기록도 함께 사라지고 되돌릴 수 없어요. 기록을 남기려면 보관하세요.")
        }
    }

    private func setStatus(_ status: Subscription.Status) {
        model.perform { try $0.setStatus(subscription.id, to: status) }
    }
}

extension Subscription.Phase {
    var color: Color {
        switch self {
        case .active: Color(hex: "34C759")
        case .trial: .primary
        case .ended, .canceled, .archived: .secondary
        }
    }
}
