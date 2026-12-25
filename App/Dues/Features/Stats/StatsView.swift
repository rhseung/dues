import DuesData
import SwiftUI

struct StatsView: View {
    @Environment(AppModel.self) private var model
    @State private var year: Int?

    var body: some View {
        GeometryReader { proxy in
            content(chartHeight: 290 + max(0, proxy.size.height - MainWindow.baseHeight))
        }
    }

    private func content(chartHeight: CGFloat) -> some View {
        let selected = year ?? model.today.year
        let calculator = model.calculator
        let spending = calculator.year(selected)
        let growth = spending.growthPercent(over: calculator.year(selected - 1))
        return ZStack(alignment: .top) {
            // 메뉴와 카드 사이가 아니라 창 가운데에 맞춰야 차트가 가장 크게 들어간다.
            chart(spending, chartHeight).frame(height: chartHeight).padding(.top, 38)
            controls(spending)
            VStack(spacing: 6) {
                Spacer()
                if !spending.total.missingRates.isEmpty {
                    MissingRatesLabel(total: spending.total)
                }
                HStack(spacing: 10) {
                    card(
                        selected < model.today.year ? "연간\n지출" : "연간\n예측",
                        "wallet.bifold", spending.total.money, growth)
                    card(
                        "월평균\n비용", "arrow.triangle.2.circlepath", spending.monthlyAverage, nil)
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private func chart(_ spending: YearlySpending, _ height: CGFloat) -> some View {
        switch model.navigation.chart {
        case .year: YearRadar(spending: spending, height: height)
        case .category: CategoryDonut(spending: spending, diameter: height - 80)
        }
    }

    private func controls(_ spending: YearlySpending) -> some View {
        @Bindable var navigation = model.navigation
        return HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 9) {
                CapsuleMenu(
                    label: "연도",
                    selection: Binding(get: { year ?? model.today.year }, set: { year = $0 }),
                    options: years.map { ($0, String($0)) })
                Text("구독 \(paidCount(spending))개")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .padding(.leading, 3)
            }
            Spacer()
            CapsuleMenu(
                label: "차트", selection: $navigation.chart,
                options: [(.year, "월별"), (.category, "카테고리")])
        }
        .padding(.top, 14)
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
                Text(model.compactText(money))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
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

struct NoPaymentsPill: View {
    var body: some View {
        Text("결제가 없어요")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .frame(height: 24)
            .background(Color.card, in: .capsule)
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
