import Charts
import DuesData
import SwiftUI

struct PriceHistoryView: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?
    @State private var isAdding = false

    private struct Entry: Identifiable {
        let day: CalendarDay
        let price: Money
        let previous: Money?
        var id: CalendarDay { day }
    }

    private var entries: [Entry] {
        let prices = subscription.prices
        var result = [Entry(day: subscription.startDay, price: prices.initial, previous: nil)]
        for change in prices.changes {
            result.append(
                Entry(day: change.effectiveDay, price: change.price, previous: result.last?.price))
        }
        return result
    }

    var body: some View {
        VStack(spacing: Spacing.between) {
            HStack(spacing: 10) {
                ServiceIconView(icon: subscription.icon, name: subscription.name, size: 34)
                VStack(alignment: .leading) {
                    Text("가격 기록").font(.system(size: 16, weight: .bold))
                    HStack(spacing: 8) {
                        Text(subscription.name).lineLimit(1)
                        Text(subscription.cycle.label)
                    }
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            chart
            ScrollView {
                GroupPanel {
                    ForEach(entries.reversed()) { row($0) }
                }
            }
            .fadingScroll()
            HStack(spacing: 8) {
                Button {
                    isAdding = true
                } label: {
                    Text("가격 변경 추가").frame(maxWidth: .infinity)
                }
                .popover(isPresented: $isAdding) {
                    PriceChangeForm(subscription: subscription, isPresented: $isAdding)
                }
                Button {
                    sheet = .detail(subscription.id)
                } label: {
                    Text("완료").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.cancelAction)
            }
            .controlSize(.large)
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 400, height: 470)
    }

    private var chart: some View {
        let current = subscription.prices.price(on: model.today)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.text(current)).font(.system(size: 22, weight: .bold, design: .rounded))
                Spacer()
                if let percent = growth(from: subscription.prices.initial, to: current) {
                    Text("처음보다").foregroundStyle(.secondary)
                    Text(percent > 0 ? "+\(percent)%" : "\(percent)%").bold()
                        .foregroundStyle(percent > 0 ? Color.increase : .primary)
                }
            }
            Chart(points) { point in
                LineMark(x: .value("날짜", point.day.date), y: .value("금액", point.price.amount))
                    .interpolationMethod(.stepEnd)
            }
            .foregroundStyle(.primary)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel(
                        format: .dateTime.year().month(.twoDigits), collisionResolution: .greedy)
                }
            }
            .frame(height: 86)
            .accessibilityLabel("가격 변화 그래프")
        }
        .padding(Spacing.card)
        .background(Color.group, in: .rect(cornerRadius: 14))
    }

    /// 마지막 가격을 오늘까지 이어 그린다.
    private var points: [Entry] {
        guard let last = entries.last, last.day < model.today else { return entries }
        return entries + [Entry(day: model.today, price: last.price, previous: last.price)]
    }

    private func row(_ entry: Entry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.text(entry.price)).fontWeight(.semibold)
                Text("\(entry.day.longText)부터").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Text(difference(entry)).font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            if entry.previous != nil {
                Button("이 변경 지우기", systemImage: "trash") {
                    model.perform { try $0.removePriceChange(subscription.id, on: entry.day) }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("이 변경 지우기")
            }
        }
        .tallPanelRow()
    }

    private func difference(_ entry: Entry) -> String {
        guard let previous = entry.previous else { return "시작" }
        guard previous.currency == entry.price.currency else { return "통화 변경" }
        let change = Money(
            minorUnits: entry.price.minorUnits - previous.minorUnits, currency: previous.currency)
        return (change.minorUnits > 0 ? "+" : "") + model.text(change)
    }

    private func growth(from first: Money, to last: Money) -> Int? {
        guard first.currency == last.currency, first.minorUnits > 0, first != last else {
            return nil
        }
        let ratio = Decimal(last.minorUnits - first.minorUnits) * 100 / Decimal(first.minorUnits)
        return Int(NSDecimalNumber(decimal: ratio).doubleValue.rounded())
    }
}

private struct PriceChangeForm: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var isPresented: Bool
    @State private var amount = ""
    @State private var date = Date.now

    var body: some View {
        let currency = subscription.prices.price(on: model.today).currency
        let price = Decimal(strict: amount.filter { $0 != "," }).flatMap { Money($0, currency) }
        Form {
            TextField("새 금액 (\(currency.rawValue))", text: $amount)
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
        .padding(Spacing.edge)
        .frame(width: 260)
    }
}
