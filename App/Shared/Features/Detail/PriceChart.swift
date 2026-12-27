import Charts
import DuesFeatures
import SwiftUI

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
