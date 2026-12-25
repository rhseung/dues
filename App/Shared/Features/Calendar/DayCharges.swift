import DuesData
import SwiftUI

extension CalendarDay {
    /// `12월 9일 수요일`
    var title: String { "\(month)월 \(day)일 \(Self.weekdays[weekdayFromMonday])요일" }
}

/// 하루의 결제와, 그날 시작하는 구독을 넣는 줄.
struct DayCharges: View {
    @Environment(AppModel.self) private var model
    let day: CalendarDay
    let charges: [Charge]
    let open: (Sheet) -> Void

    var body: some View {
        GroupPanel {
            ForEach(charges, id: \.self) { charge in
                if let subscription = model.library.subscription(charge.subscriptionID) {
                    row(charge, subscription)
                }
            }
            Button {
                open(.presets(startDay: day))
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus")
                        .frame(width: Metrics.chargeIcon, height: Metrics.chargeIcon)
                        .background(Color.chip, in: .circle)
                    Text("구독 추가").fontWeight(.semibold)
                    Spacer()
                }
                .tallPanelRow()
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func row(_ charge: Charge, _ subscription: Subscription) -> some View {
        Button {
            open(.detail(subscription.id))
        } label: {
            HStack(spacing: 10) {
                ServiceIconView(
                    icon: subscription.icon, name: subscription.name, size: Metrics.chargeIcon)
                VStack(alignment: .leading, spacing: 1) {
                    Text(subscription.name).fontWeight(.semibold).lineLimit(1)
                    HStack(spacing: 8) {
                        Text(subscription.cycle.label)
                        Text(priceText(charge)).fontDesign(.rounded)
                    }
                    .font(.panelCaption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .tallPanelRow()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func priceText(_ charge: Charge) -> String {
        let converted = model.convertedText(charge.price).map { " (\($0))" } ?? ""
        return "\(model.text(charge.price))\(converted)"
    }
}

struct DayTotal: View {
    @Environment(AppModel.self) private var model
    let charges: [Charge]

    var body: some View {
        GroupPanel {
            PanelRow(label: "합계") {
                Text(model.text(model.calculator.total(of: charges).money))
                    .bold().fontDesign(.rounded)
            }
        }
    }
}
