import DuesData
import SwiftUI

/// 아이폰의 통계. 화면이 좁아서 월별과 카테고리를 위아래로 놓는다.
struct StatsPage: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int?
    @State private var category = 0

    var body: some View {
        let selected = year ?? model.today.year
        let calculator = model.calculator
        let spending = calculator.year(selected)
        GeometryReader { proxy in
            let width = proxy.size.width - Spacing.edge * 2
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: Spacing.between) {
                        StatsCards(
                            spending: spending,
                            growth: spending.growthPercent(over: calculator.year(selected - 1)))
                        if !spending.total.missingRates.isEmpty {
                            MissingRatesLabel(total: spending.total)
                        }
                    }
                    MonthlyChart(
                        spending: spending, size: CGSize(width: width, height: width - 12))
                    VStack(spacing: 20) {
                        CategoryDonut(
                            spending: spending, diameter: min(width - 90, 280),
                            selected: $category)
                        CategoryLegend(spending: spending, selected: $category)
                    }
                }
                .padding(.horizontal, Spacing.edge)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.never)
        }
        .navigationTitle("통계")
        .navigationSubtitle("구독 \(spending.subscriptionCount)개")
        .toolbar { ToolbarItem(placement: .topBarTrailing) { yearMenu(selected) } }
        .onChange(of: selected) { category = 0 }
    }

    private func yearMenu(_ selected: Int) -> some View {
        Menu(String(selected)) {
            Picker("연도", selection: Binding(get: { selected }, set: { year = $0 })) {
                ForEach(model.statsYears, id: \.self) { Text(String($0)).tag($0) }
            }
            .pickerStyle(.inline)
        }
        .fontDesign(.rounded)
        .accessibilityLabel("연도")
        .accessibilityValue(String(selected))
    }
}
