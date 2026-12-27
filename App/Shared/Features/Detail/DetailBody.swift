import DuesCore
import SwiftUI

struct DetailBody: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        VStack(spacing: 10) {
            title
            facts
            groups
            if !subscription.notes.isEmpty { notes }
            // 위쪽 버튼 줄에 두면 Mac에서 줄이 길어져 가운데 로고를 가린다.
            if let url = subscription.cancelURL {
                Button("해지 페이지", systemImage: "arrow.up.right") { openURL(url) }
                    .buttonStyle(PillButtonStyle())
                    .padding(.top, 6)
            }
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
            HStack(spacing: 8) {
                Text(subscription.cycle.label)
                Text(model.text(subscription.prices.price(on: model.today))).fontDesign(.rounded)
            }
            .font(.panel)
            // 밝거나 어두운 서비스 색도 바탕에서 읽히게 글자색을 섞는다.
            .foregroundStyle(subscription.accent.mix(with: .primary, by: 0.45))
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
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: Metrics.rowIcon * 0.55, weight: .semibold))
                            .frame(width: Metrics.rowIcon, height: Metrics.rowIcon)
                            .background(Color.chip, in: .circle)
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
                if let next {
                    Text(next.day.longText)
                    Text(next.day.relativeText(from: model.today)).foregroundStyle(.secondary)
                } else {
                    Text("없음")
                }
            }
            if let planned = subscription.plannedCancelDay, subscription.status == .active {
                PanelRow(label: "해지 예정일") {
                    Text(planned.longText)
                    Text(planned.relativeText(from: model.today)).foregroundStyle(.secondary)
                }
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

    @ViewBuilder private var groups: some View {
        GroupPanel(radius: Metrics.detailRadius) {
            PanelRow(label: "카테고리", icon: "tag") {
                if let category = model.library.category(subscription.categoryID) {
                    Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                    Text(category.name)
                } else {
                    Text("없음")
                }
            }
        }
        GroupPanel(radius: Metrics.detailRadius) {
            if let method = model.library.paymentMethod(subscription.paymentMethodID) {
                PanelRow(label: "결제 수단", icon: "creditcard") { Text(method.label) }
            }
            PanelRow(label: "목록", icon: "list.bullet") {
                Text(model.library.list(subscription.listID)?.name ?? "없음")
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

extension Subscription.Phase {
    var color: Color {
        switch self {
        case .active: Color(hex: "34C759")
        case .trial: .primary
        case .ended, .canceled, .archived: .secondary
        }
    }
}
