import DuesCore
import SwiftUI

/// 아이패드의 통계. 위아래 카드가 같은 두 열에 맞는다.
struct StatsView: View {
    @Environment(AppModel.self) private var model
    @State private var category = 0
    @State private var month: Int?

    private enum Layout {
        static let gap: CGFloat = 14
        static let radius: CGFloat = 28
        static let padding: CGFloat = 22
    }

    var body: some View {
        let spending = model.stats.spending
        VStack(spacing: Layout.gap) {
            if !spending.total.missingRates.isEmpty { MissingRatesLabel(total: spending.total) }
            HStack(spacing: Layout.gap) {
                months(spending)
                categories(spending)
            }
            StatsCards(
                spending: spending, spacing: Layout.gap, radius: Layout.radius,
                padding: Layout.padding)
        }
        .padding(.horizontal, Metrics.tablePadding)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .onChange(of: spending.year) {
            category = 0
            month = nil
        }
        .background {
            ColorBleed(colors: model.stats.bleedColors(spending, category: category))
                .padding(.top, -TopBar.height)
        }
    }

    private func months(_ spending: YearlySpending) -> some View {
        let index = month ?? spending.initialMonth(today: model.today)
        return card(.statsByMonth) {
            Text(YearMonth.name(ofMonth: index)).foregroundStyle(.secondary)
            Text(model.compactText(spending.months[index].total.money))
                .fontWeight(.semibold).fontDesign(.rounded)
        } content: {
            GeometryReader { proxy in
                YearRadar(
                    spending: spending, size: proxy.size,
                    selected: Binding(get: { index }, set: { month = $0 }))
            }
        }
    }

    private func categories(_ spending: YearlySpending) -> some View {
        card(.fieldCategory) {
            Text(.commonSubscriptionCount(spending.subscriptionCount)).foregroundStyle(.secondary)
        } content: {
            VStack(spacing: Layout.gap) {
                GeometryReader { proxy in
                    CategoryDonut(
                        spending: spending,
                        diameter: max(min(proxy.size.width, proxy.size.height, 380), 120),
                        selected: $category
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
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
            }
        }
    }

    private func card(
        _ title: LocalizedStringResource, @ViewBuilder detail: () -> some View,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Text(title).font(.barTitle)
                Spacer()
                detail()
            }
            .font(.subheadline)
            content()
        }
        .padding(Layout.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .panelBackground(radius: Layout.radius)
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
            Circle().fill(model.stats.color(of: share)).frame(width: 9, height: 9)
            Text(model.stats.name(of: share)).fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? .primary : .secondary)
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
