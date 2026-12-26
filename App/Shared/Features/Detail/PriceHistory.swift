import Charts
import DuesFeatures
import SwiftUI

struct PriceEntryRow: View {
    @Environment(AppModel.self) private var model
    let entry: PriceEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.text(entry.price)).fontWeight(.semibold).fontDesign(.rounded)
                Text("\(entry.day.longText)부터").font(.panelCaption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(difference).font(.panelNote.weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
        }
    }

    private var difference: String {
        guard entry.previous != nil else { return "시작" }
        guard let change = entry.difference else { return "통화 변경" }
        return (change.minorUnits > 0 ? "+" : "") + model.text(change)
    }
}

struct PriceChart: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription

    var body: some View {
        let trend = PriceTrend(subscription, on: model.today)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.text(trend.current)).font(.priceTotal)
                Spacer()
                if let percent = trend.growthPercent {
                    Text("처음보다").foregroundStyle(.secondary)
                    Text(percent > 0 ? "+\(percent)%" : "\(percent)%").bold().fontDesign(.rounded)
                        .foregroundStyle(percent > 0 ? Color.increase : .primary)
                }
            }
            Chart(trend.points) { point in
                LineMark(x: .value("날짜", point.day.date), y: .value("금액", point.price.amount))
                    .interpolationMethod(.stepEnd)
            }
            .foregroundStyle(.primary)
            .chartYScale(domain: trend.range)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(
                        format: .dateTime.year().month(.twoDigits), collisionResolution: .greedy
                    )
                    .font(.chartDate)
                }
            }
            .frame(height: 86)
            .accessibilityLabel("가격 변화 그래프")
        }
        .padding(Spacing.card)
        .background(Color.group, in: .rect(cornerRadius: Metrics.panelRadius))
    }
}

struct PriceChangeForm: View {
    @State private var form: PriceChangeModel
    @Binding var isPresented: Bool

    init(_ form: PriceChangeModel, isPresented: Binding<Bool>) {
        _form = State(initialValue: form)
        _isPresented = isPresented
    }

    var body: some View {
        Form {
            Group {
                TextField("새 금액 (\(form.currency.rawValue))", text: $form.amountText)
                    .amountKeyboard().fontDesign(.rounded)
                DatePicker(
                    "언제부터",
                    selection: Binding(
                        get: { form.day.date }, set: { form.day = CalendarDay($0) }),
                    in: form.earliestDay.date..., displayedComponents: .date)
                Button("추가") { if form.add() { isPresented = false } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!form.canAdd)
            }
            .settingsRows()
        }
    }
}
