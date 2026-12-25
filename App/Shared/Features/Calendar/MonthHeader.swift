import DuesData
import SwiftUI

struct MonthHeader: View {
    @Environment(AppModel.self) private var model
    @Binding var month: YearMonth
    let total: Total
    let largest: Charge?

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                step(-1, "이전 달", "chevron.left")
                Button(month.title) { month = model.today.yearMonth }
                    .buttonStyle(.plain)
                    .font(.monthTitle)
                    .help("이번 달로 가기")
                step(1, "다음 달", "chevron.right")
            }
            .foregroundStyle(.secondary)
            Text(model.text(total.money))
                .font(.monthTotal)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .animation(.snappy, value: total)
                .accessibilityLabel("\(month.title) 합계 \(model.text(total.money))")
            if total.missingRates.isEmpty { pill } else { MissingRatesLabel(total: total) }
        }
    }

    private func step(_ months: Int, _ label: String, _ symbol: String) -> some View {
        Button(label, systemImage: symbol) { month = month.adding(months: months) }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .font(.system(size: Metrics.monthStep * 0.2 + 6, weight: .semibold))
            .frame(width: Metrics.monthStep, height: Metrics.monthStep)
            .contentShape(.rect)
            .help(label)
    }

    @ViewBuilder private var pill: some View {
        if let largest, let subscription = model.library.subscription(largest.subscriptionID) {
            HStack(spacing: 8) {
                Circle().fill(subscription.accent).frame(width: 7, height: 7)
                Text(subscription.name).lineLimit(1)
                Text(model.text(largest.price)).fontDesign(.rounded)
            }
            .font(.monthPill)
            .padding(.horizontal, 14)
            .frame(height: Metrics.monthPillHeight)
            .background(Color.cell, in: .capsule)
            .help("이달에 가장 큰 결제")
            .accessibilityElement(children: .combine)
            .accessibilityHint("이달에 가장 큰 결제")
        } else {
            Text("일반 월")
                .font(.panelNote.weight(.semibold))
                .foregroundStyle(Color(light: "2F7A2B", dark: "7FCF83"))
                .padding(.horizontal, 12)
                .frame(height: Metrics.monthPillHeight - 4)
                .background(Color(light: "E7F5E4", dark: "2F3F31"), in: .capsule)
        }
    }
}
