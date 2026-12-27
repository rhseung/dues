import DuesData
import SwiftUI

struct StatsCards: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    var spacing: CGFloat = Spacing.between
    var radius: CGFloat = Metrics.panelRadius
    var padding: CGFloat = Spacing.edge

    var body: some View {
        let growth = spending.growthPercent(over: model.calculator.year(spending.year - 1))
        HStack(spacing: spacing) {
            card(
                spending.year < model.today.year ? "연간 지출" : "연간 예측", spending.total.money, growth)
            card("월평균 비용", spending.monthlyAverage, nil)
        }
    }

    private func card(_ label: String, _ money: Money, _ growth: Int?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).foregroundStyle(.secondary)
                Spacer()
                if let growth { GrowthLabel(percent: growth).bold() }
            }
            .font(.panelNote)
            Text(model.compactText(money))
                .font(.statAmount)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .help(model.text(money))
        }
        .padding(.horizontal, padding)
        .frame(maxWidth: .infinity, minHeight: Metrics.statHeight, alignment: .leading)
        .panelBackground(radius: radius)
        .accessibilityElement(children: .combine)
    }
}
