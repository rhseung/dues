import DuesData
import SwiftUI

/// 아이패드의 통계. 월별과 카테고리를 나란히 놓는다.
struct StatsView: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int?
    @State private var category = 0

    var body: some View {
        let selected = year ?? model.today.year
        let calculator = model.calculator
        let spending = calculator.year(selected)
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                YearMenu(year: $year)
                Text("구독 \(spending.subscriptionCount)개")
                    .font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                if !spending.total.missingRates.isEmpty {
                    MissingRatesLabel(total: spending.total)
                }
            }
            GeometryReader { proxy in charts(spending, in: proxy.size) }
            StatsCards(
                spending: spending,
                growth: spending.growthPercent(over: calculator.year(selected - 1))
            )
        }
        .padding(.horizontal, 32)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .onChange(of: selected) { category = 0 }
    }

    private func charts(_ spending: YearlySpending, in size: CGSize) -> some View {
        let width = (size.width - 24) / 2
        let legend = CGFloat(spending.categories.count) * LegendRow.height
        return HStack(spacing: 24) {
            MonthlyChart(
                spending: spending,
                size: CGSize(width: width, height: min(width + 20, size.height - 30))
            )
            .frame(width: width)
            VStack(spacing: 24) {
                CategoryDonut(
                    spending: spending,
                    diameter: max(min(width - 60, size.height - legend - 60, 300), 140),
                    selected: $category)
                VStack(spacing: 0) {
                    ForEach(Array(spending.categories.enumerated()), id: \.offset) { index, share in
                        Button {
                            category = index
                        } label: {
                            LegendRow(
                                share: share, spending: spending, isSelected: index == category)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 320)
            }
            .frame(width: width)
        }
        .frame(height: size.height)
    }
}

private struct LegendRow: View {
    static let height: CGFloat = 34

    @Environment(AppModel.self) private var model
    let share: CategorySpending
    let spending: YearlySpending
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Circle().fill(model.categoryColor(share)).frame(width: 9, height: 9)
            Text(model.categoryName(share)).fontWeight(isSelected ? .semibold : .regular)
            Spacer()
            Text(model.compactText(share.total.money)).fontWeight(.semibold).fontDesign(.rounded)
            Text("\(share.percent(of: spending))%").foregroundStyle(.secondary).fontDesign(.rounded)
                .frame(width: 42, alignment: .trailing)
        }
        .font(.subheadline)
        .frame(height: Self.height)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
