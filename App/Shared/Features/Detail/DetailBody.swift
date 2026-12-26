import DuesData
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

struct StatusMenu: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription

    var body: some View {
        let phase = subscription.phase(on: model.today)
        Menu {
            Button("활성") { setStatus(.active) }
            Button("해지됨") { setStatus(.canceled(on: model.today)) }
            Button("보관됨") { setStatus(.archived(on: model.today)) }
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
        .accessibilityLabel("상태: \(phase.label)")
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

extension View {
    func confirmsDeletion(
        of subscription: Subscription, isPresented: Binding<Bool>, sheet: Binding<Sheet?>
    ) -> some View {
        modifier(
            DeleteConfirmation(subscription: subscription, isPresented: isPresented, sheet: sheet))
    }
}

private struct DeleteConfirmation: ViewModifier {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var isPresented: Bool
    @Binding var sheet: Sheet?

    func body(content: Content) -> some View {
        content.alert(
            "\(subscription.name) 구독을 지울까요?", isPresented: $isPresented
        ) {
            Button("영구 삭제", role: .destructive) {
                if model.perform({ try $0.delete(subscription.id) }) != nil { sheet = nil }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("지출 기록도 함께 사라지고 되돌릴 수 없어요. 기록을 남기려면 보관하세요.")
        }
    }
}
