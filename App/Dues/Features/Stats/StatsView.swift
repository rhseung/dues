import DuesCore
import SwiftUI

struct StatsView: View {
    @Environment(AppModel.self) private var model
    @State private var hoveredMonth: Int?
    @State private var category = 0

    var body: some View {
        let spending = model.stats.spending
        let isCategory = model.navigation.chart == .category
        VStack(spacing: 8) {
            // 메뉴 아래가 아니라 메뉴와 나란히 놓아야 차트가 가장 크게 들어간다.
            GeometryReader { proxy in
                chart(spending, in: proxy.size)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .overlay(alignment: .top) { controls(spending) }
            if !spending.total.missingRates.isEmpty { MissingRatesLabel(total: spending.total) }
            StatsCards(spending: spending)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 18)
        .background {
            ColorBleed(
                colors: model.stats.bleedColors(spending, category: isCategory ? category : nil))
        }
        .onChange(of: spending.year) { category = 0 }
    }

    @ViewBuilder private func chart(_ spending: YearlySpending, in size: CGSize) -> some View {
        switch model.navigation.chart {
        case .year:
            YearRadar(
                spending: spending, size: CGSize(width: min(size.width, 440), height: size.height),
                selected: $hoveredMonth)
        case .category:
            VStack(spacing: 6) {
                CategoryDonut(
                    spending: spending, diameter: min(max(size.height - 14, 120), 340),
                    selected: $category)
                CategoryDots(spending: spending, selected: category)
            }
        }
    }

    private func controls(_ spending: YearlySpending) -> some View {
        HStack(spacing: 10) {
            YearMenu()
            Text(.commonSubscriptionCount(spending.subscriptionCount)).font(.panelNote)
                .foregroundStyle(.secondary)
            Spacer()
            ChartMenu()
        }
    }
}
