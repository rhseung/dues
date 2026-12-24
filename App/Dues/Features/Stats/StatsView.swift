import DuesData
import SwiftUI

struct StatsView: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int?
    @State private var chart = Chart.year

    private enum Chart { case year, category }

    var body: some View {
        let selected = year ?? model.today.year
        let calculator = model.calculator
        let spending = calculator.year(selected)
        let growth = spending.growthPercent(over: calculator.year(selected - 1))
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("연도", selection: $year) {
                        ForEach(years, id: \.self) { Text(String($0)).tag(Optional($0)) }
                    }
                    .compactMenu()
                    Text("구독 \(paidCount(spending))개")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
                Picker("차트", selection: $chart) {
                    Text("월별").tag(Chart.year)
                    Text("카테고리").tag(Chart.category)
                }
                .compactMenu()
            }
            .frame(height: 0, alignment: .top)
            .zIndex(1)
            if spending.total.money.minorUnits == 0 {
                ContentUnavailableView(
                    "\(String(selected))년에는 결제가 없어요", systemImage: "chart.pie",
                    description: Text("구독을 추가하면 월별 지출과 카테고리 비중을 볼 수 있어요."))
            } else if chart == .year {
                YearRadar(spending: spending)
            } else {
                CategoryDonut(spending: spending)
            }
            if !spending.total.missingRates.isEmpty {
                MissingRatesLabel(total: spending.total)
            }
            HStack(spacing: 10) {
                card(
                    selected < model.today.year ? "연간\n지출" : "연간\n예측",
                    "chart.line.uptrend.xyaxis", spending.total.money, growth)
                card("월평균\n비용", "calendar", spending.monthlyAverage, nil)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 14)
        .padding(.bottom, 22)
        .onAppear { year = selected }
    }

    private var years: [Int] {
        let first = model.visibleSubscriptions.map(\.startDay.year).min() ?? model.today.year
        return Array((min(first, model.today.year)...model.today.year + 1).reversed())
    }

    private func paidCount(_ spending: YearlySpending) -> Int {
        spending.categories.reduce(into: Set<UUID>()) { $0.formUnion($1.subscriptionIDs) }.count
    }

    private func card(
        _ label: String, _ symbol: String, _ money: Money, _ growth: Int?
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(.secondary)
                .frame(width: 30, height: 30)
                .background(Color.control, in: .circle)
                .accessibilityHidden(true)
            Text(label).font(.system(size: 11.5)).foregroundStyle(.secondary)
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text(model.compactText(money)).font(.system(size: 14, weight: .bold))
                    .help(model.text(money))
                if let growth {
                    Text(growth > 0 ? "↑ \(growth)%" : growth < 0 ? "↓ \(-growth)%" : "변화 없음")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(growth > 0 ? Color.increase : .secondary)
                        .help("지난해보다")
                        .accessibilityLabel("지난해보다 \(growth)퍼센트")
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(Color.card, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

struct MissingRatesLabel: View {
    let total: Total

    var body: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        Label("\(codes) 환율이 없어 합계에서 빠졌어요", systemImage: "exclamationmark.triangle")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color.increase)
            .frame(height: 28)
    }
}
