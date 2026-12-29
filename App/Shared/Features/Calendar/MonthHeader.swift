import DuesCore
import SwiftUI

struct MonthHeader: View {
    @Environment(AppModel.self) private var model
    @Binding var month: YearMonth
    let total: Total

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                step(-1, .calendarPreviousMonth, "chevron.left")
                Button(month.title) { month = model.today.yearMonth }
                    .buttonStyle(.plain)
                    .font(.monthTitle)
                    .help(.calendarThisMonth)
                step(1, .calendarNextMonth, "chevron.right")
            }
            .foregroundStyle(.secondary)
            Text(model.text(total.money))
                .font(.monthTotal)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .animation(.snappy, value: total)
                .accessibilityLabel(.calendarMonthTotal(month.title, model.text(total.money)))
            if !total.missingRates.isEmpty { MissingRatesLabel(total: total) }
        }
    }

    private func step(_ months: Int, _ label: LocalizedStringResource, _ symbol: String)
        -> some View
    {
        Button(label, systemImage: symbol) { month = month.adding(months: months) }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .font(.system(size: Metrics.monthStep * 0.2 + 6, weight: .semibold))
            .frame(width: Metrics.monthStep, height: Metrics.monthStep)
            .contentShape(.rect)
            .help(label)
    }
}
