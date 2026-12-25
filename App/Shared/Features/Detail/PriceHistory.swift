import Charts
import DuesData
import SwiftUI

struct PriceEntry: Identifiable {
    let day: CalendarDay
    let price: Money
    let previous: Money?
    var id: CalendarDay { day }

    /// 오래된 가격부터.
    static func all(of subscription: Subscription) -> [PriceEntry] {
        let prices = subscription.prices
        var result = [PriceEntry(day: subscription.startDay, price: prices.initial, previous: nil)]
        for change in prices.changes {
            result.append(
                PriceEntry(
                    day: change.effectiveDay, price: change.price, previous: result.last?.price))
        }
        return result
    }
}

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
        guard let previous = entry.previous else { return "시작" }
        guard previous.currency == entry.price.currency else { return "통화 변경" }
        let change = Money(
            minorUnits: entry.price.minorUnits - previous.minorUnits, currency: previous.currency)
        return (change.minorUnits > 0 ? "+" : "") + model.text(change)
    }
}

struct PriceChart: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription

    var body: some View {
        let current = subscription.prices.price(on: model.today)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.text(current)).font(.priceTotal)
                Spacer()
                if let percent = growth(from: subscription.prices.initial, to: current) {
                    Text("처음보다").foregroundStyle(.secondary)
                    Text(percent > 0 ? "+\(percent)%" : "\(percent)%").bold().fontDesign(.rounded)
                        .foregroundStyle(percent > 0 ? Color.increase : .primary)
                }
            }
            Chart(points) { point in
                LineMark(x: .value("날짜", point.day.date), y: .value("금액", point.price.amount))
                    .interpolationMethod(.stepEnd)
            }
            .foregroundStyle(.primary)
            .chartYScale(domain: range)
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

    /// 마지막 가격을 오늘까지 이어 그린다.
    private var points: [PriceEntry] {
        let entries = PriceEntry.all(of: subscription)
        guard let last = entries.last, last.day < model.today else { return entries }
        return entries + [PriceEntry(day: model.today, price: last.price, previous: last.price)]
    }

    /// 가격이 바뀐 적이 없으면 선을 가운데에 둔다. 0에서 시작하면 금액 밑에 붙어 밑줄처럼 보인다.
    private var range: ClosedRange<Decimal> {
        let amounts = points.map(\.price.amount)
        let (low, high) = (amounts.min() ?? 0, amounts.max() ?? 0)
        guard low == high else { return 0...high }
        let margin = max(high / 2, 1)
        return low - margin...high + margin
    }

    private func growth(from first: Money, to last: Money) -> Int? {
        guard first.currency == last.currency, first.minorUnits > 0, first != last else {
            return nil
        }
        let ratio = Decimal(last.minorUnits - first.minorUnits) * 100 / Decimal(first.minorUnits)
        return Int(NSDecimalNumber(decimal: ratio).doubleValue.rounded())
    }
}

struct PriceChangeForm: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var isPresented: Bool
    @State private var amount = ""
    @State private var date = Date.now

    var body: some View {
        let currency = subscription.prices.price(on: model.today).currency
        let price = Decimal(strict: amount.filter { $0 != "," }).flatMap { Money($0, currency) }
        Form {
            Group {
                TextField("새 금액 (\(currency.rawValue))", text: $amount)
                    .amountKeyboard().fontDesign(.rounded)
                DatePicker(
                    "언제부터", selection: $date, in: subscription.startDay.date...,
                    displayedComponents: .date)
                Button("추가") {
                    guard let price else { return }
                    let saved = model.perform {
                        try $0.setPrice(subscription.id, price, from: CalendarDay(date))
                    }
                    if saved != nil { isPresented = false }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(price == nil || price.map { $0.minorUnits < 0 } == true)
            }
            .settingsRows()
        }
    }
}
