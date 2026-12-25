import DuesData
import SwiftUI

/// 아이폰의 통계. 월별과 카테고리 차트를 바꿔 가며 본다.
struct StatsPage: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int?
    @State private var category = 0

    var body: some View {
        let selected = year ?? model.today.year
        let calculator = model.calculator
        let spending = calculator.year(selected)
        VStack(spacing: 0) {
            controls(spending)
            GeometryReader { proxy in
                chart(spending, in: proxy.size)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if !spending.total.missingRates.isEmpty { MissingRatesLabel(total: spending.total) }
            StatsCards(
                spending: spending,
                growth: spending.growthPercent(over: calculator.year(selected - 1))
            )
            .padding(.top, 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .font(.panel)
        .background(Color.sheet)
        .navigationTitle("통계")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func chart(_ spending: YearlySpending, in size: CGSize) -> some View {
        switch model.navigation.chart {
        case .year:
            MonthlyChart(
                spending: spending,
                size: CGSize(width: size.width, height: min(size.width, size.height - 28)))
        case .category:
            VStack(spacing: 14) {
                CategoryDonut(
                    spending: spending, diameter: max(min(size.width, size.height - 24) - 50, 80),
                    selected: $category)
                dots(spending)
            }
            .onChange(of: spending.year) { category = 0 }
        }
    }

    private func dots(_ spending: YearlySpending) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(spending.categories.enumerated()), id: \.offset) { index, share in
                Circle()
                    .fill(index == category ? model.categoryColor(share) : .primary.opacity(0.25))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityHidden(true)
    }

    private func controls(_ spending: YearlySpending) -> some View {
        @Bindable var navigation = model.navigation
        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                YearMenu(year: $year)
                Text("구독 \(spending.subscriptionCount)개")
                    .font(.footnote).foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
            Spacer()
            CapsuleMenu(
                label: "차트", selection: $navigation.chart,
                options: [(.year, "월별"), (.category, "카테고리")])
        }
    }
}
