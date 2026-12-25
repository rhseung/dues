import DuesData
import SwiftUI

struct StatsCards: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let growth: Int?

    var body: some View {
        HStack(spacing: 10) {
            card(
                spending.year < model.today.year ? "연간 지출" : "연간 예측", spending.total.money, growth)
            card("월평균 비용", spending.monthlyAverage, nil)
        }
    }

    private func card(_ label: String, _ money: Money, _ growth: Int?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label).foregroundStyle(.secondary)
                Spacer()
                if let growth { GrowthLabel(percent: growth).bold() }
            }
            .font(.footnote)
            Text(model.compactText(money))
                .font(.system(.title2, design: .rounded, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        .panelBackground()
        .accessibilityElement(children: .combine)
    }
}

/// 연도별 지출과 고른 달. 고르지 않았으면 이번 달, 다른 해면 가장 많이 쓴 달이다.
struct MonthlyChart: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let size: CGSize
    @State private var picked: Int?

    var body: some View {
        let index = picked ?? initial
        let month = spending.months[index]
        VStack(spacing: 4) {
            YearRadar(
                spending: spending, size: size,
                selected: Binding(get: { index }, set: { picked = $0 }))
            HStack(spacing: 8) {
                Text("\(index + 1)월").foregroundStyle(.secondary)
                Text(model.compactText(month.total.money)).bold().fontDesign(.rounded)
            }
            .font(.body)
            .accessibilityHidden(true)
        }
        .onChange(of: spending.year) { picked = nil }
    }

    private var initial: Int {
        if spending.year == model.today.year { return model.today.month - 1 }
        let amounts = spending.months.map(\.total.money.minorUnits)
        return amounts.indices.max { amounts[$0] < amounts[$1] } ?? 0
    }
}

struct YearMenu: View {
    @Environment(AppModel.self) private var model
    @Binding var year: Int?

    var body: some View {
        CapsuleMenu(
            label: "연도",
            selection: Binding(get: { year ?? model.today.year }, set: { year = $0 }),
            options: model.statsYears.map { ($0, String($0)) }
        )
        .fontDesign(.rounded)
    }
}
