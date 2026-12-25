import DuesData
import SwiftUI

extension AppModel {
    var statsYears: [Int] {
        let first = visibleSubscriptions.map(\.startDay.year).min() ?? today.year
        return Array((min(first, today.year)...today.year + 1).reversed())
    }

    func categoryName(_ share: CategorySpending) -> String {
        library.category(share.categoryID)?.name ?? "카테고리 없음"
    }

    func categoryColor(_ share: CategorySpending) -> Color {
        Color(hex: library.category(share.categoryID)?.colorHex ?? "8E8E93")
    }
}

extension YearlySpending {
    /// 그해에 한 번이라도 결제하는 구독 수.
    var subscriptionCount: Int {
        categories.reduce(into: Set<UUID>()) { $0.formUnion($1.subscriptionIDs) }.count
    }
}

extension AppModel {
    var shownYear: Int { navigation.statsYear ?? today.year }

    /// 통계 바탕에 번지는 색. 보고 있는 것의 색이 먼저 온다.
    func bleedColors(_ spending: YearlySpending, category: Int?) -> [Color] {
        var colors = spending.categories.map(categoryColor)
        guard !colors.isEmpty else { return [] }
        if let category, colors.indices.contains(category) {
            colors.insert(colors.remove(at: category), at: 0)
        } else {
            colors.insert(.spending, at: 0)
        }
        return colors
    }
}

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

struct YearMenu: View {
    @Environment(AppModel.self) private var model
    var isPlain = false

    var body: some View {
        @Bindable var navigation = model.navigation
        CapsuleMenu(
            label: "연도",
            selection: Binding(
                get: { model.shownYear }, set: { navigation.statsYear = $0 }),
            options: model.statsYears.map { ($0, String($0)) }, isPlain: isPlain
        )
        .fontDesign(.rounded)
    }
}

struct ChartMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var navigation = model.navigation
        CapsuleMenu(
            label: "차트", selection: $navigation.chart,
            options: [(.year, "월별"), (.category, "카테고리")])
    }
}

struct GrowthLabel: View {
    let percent: Int

    var body: some View {
        Text(percent > 0 ? "↑ \(percent)%" : percent < 0 ? "↓ \(-percent)%" : "변화 없음")
            .fontDesign(.rounded)
            .foregroundStyle(percent > 0 ? Color.increase : .secondary)
            .help("지난해보다")
            .accessibilityLabel("지난해보다 \(percent)퍼센트")
    }
}

struct NoPaymentsPill: View {
    var body: some View {
        Text("결제가 없어요")
            .font(.panelNote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .frame(height: Metrics.monthPillHeight - 4)
            .background(Color.card, in: .capsule)
    }
}

struct MissingRatesLabel: View {
    let total: Total

    var body: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        Label("\(codes) 환율이 없어 합계에서 빠졌어요", systemImage: "exclamationmark.triangle")
            .font(.panelNote.weight(.medium))
            .foregroundStyle(Color.increase)
            .frame(height: Metrics.monthPillHeight)
    }
}
