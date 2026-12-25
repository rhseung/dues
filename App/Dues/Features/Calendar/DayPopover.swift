import DuesData
import SwiftUI

struct DayPopover: View {
    @Environment(AppModel.self) private var model
    let day: CalendarDay
    let charges: [Charge]
    @Binding var sheet: Sheet?
    let close: () -> Void

    var body: some View {
        VStack(spacing: Spacing.between) {
            VStack(spacing: 2) {
                Text("구독").font(.system(size: 16, weight: .bold))
                Text(day.longText).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            if charges.count > 4 {
                ScrollView { rows }.fadingScroll().frame(height: 262)
            } else {
                rows
            }
            if !charges.isEmpty {
                GroupPanel {
                    PanelRow(label: "합계") {
                        Text(model.text(model.calculator.total(of: charges).money))
                            .bold().fontDesign(.rounded)
                    }
                }
            }
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 308)
    }

    private var rows: some View {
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
                        .frame(width: 30, height: 30)
                        .background(Color.control, in: .circle)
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
                ServiceIconView(icon: subscription.icon, name: subscription.name)
                VStack(alignment: .leading, spacing: 1) {
                    Text(subscription.name).fontWeight(.semibold).lineLimit(1)
                    HStack(spacing: 8) {
                        Text(subscription.cycle.label)
                        Text(priceText(charge))
                    }
                    .font(.system(size: 11))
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

    private func open(_ next: Sheet) {
        close()
        sheet = next
    }
}
