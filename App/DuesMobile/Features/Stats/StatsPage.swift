import DuesCore
import SwiftUI

/// 아이폰의 통계. 월별과 카테고리 차트를 바꿔 가며 본다.
struct StatsPage: View {
    @Environment(AppModel.self) private var model
    @State private var category = 0

    var body: some View {
        let spending = model.stats.spending
        let isCategory = model.navigation.chart == .category
        VStack(spacing: 0) {
            controls(spending)
            GeometryReader { proxy in
                chart(spending, in: proxy.size)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if !spending.total.missingRates.isEmpty { MissingRatesLabel(total: spending.total) }
            StatsCards(spending: spending).padding(.top, 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .font(.panel)
        .background {
            ColorBleed(
                colors: model.stats.bleedColors(spending, category: isCategory ? category : nil))
        }
        .navigationTitle(.statsTitle)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func chart(_ spending: YearlySpending, in size: CGSize) -> some View {
        switch model.navigation.chart {
        case .year:
            MonthlyChart(
                spending: spending,
                size: CGSize(width: size.width, height: min(size.width, size.height - 60)))
        case .category:
            VStack(spacing: 14) {
                CategoryDonut(
                    spending: spending, diameter: max(min(size.width - 20, size.height - 24), 120),
                    selected: $category)
                CategoryDots(spending: spending, selected: category)
            }
            .onChange(of: spending.year) { category = 0 }
        }
    }

    private func controls(_ spending: YearlySpending) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                YearMenu()
                Text(.commonSubscriptionCount(spending.subscriptionCount))
                    .font(.footnote).foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
            Spacer()
            ChartMenu()
        }
    }
}
