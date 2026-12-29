import DuesCore
import DuesData
import Observation

/// 구독 표와 목록의 상태.
@MainActor @Observable
public final class SubscriptionTableModel {
    /// 화면에 보이는 글자. 정렬과 검색은 보이는 글자를 따른다.
    public struct Labels {
        let cycle: (BillingCycle) -> String
        let phase: (Subscription.Phase) -> String
        let category: (DuesCore.Category?) -> String

        public init(
            cycle: @escaping (BillingCycle) -> String,
            phase: @escaping (Subscription.Phase) -> String,
            category: @escaping (DuesCore.Category?) -> String
        ) {
            self.cycle = cycle
            self.phase = phase
            self.category = category
        }
    }

    public struct Summary {
        public let count: Int
        public let activeCount: Int
        public let monthlyEquivalent: Total
    }

    public var query = ""
    /// `nil`이면 모든 종류다.
    public var kind: SubscriptionKind?

    private let workspace: Workspace
    private let labels: Labels

    public init(in workspace: Workspace, labels: Labels) {
        self.workspace = workspace
        self.labels = labels
    }

    public var isFiltered: Bool { !query.isEmpty || kind != nil }

    /// 고른 목록과 종류에 드는 구독의 합계. 검색어로는 거르지 않는다.
    public var summary: Summary {
        let subscriptions = subscriptions
        return Summary(
            count: subscriptions.count,
            activeCount: subscriptions.count { $0.phase(on: workspace.today) == .active },
            monthlyEquivalent: workspace.calculator(for: subscriptions)
                .monthlyEquivalent(on: workspace.today))
    }

    public func rows(
        sortedBy column: SubscriptionColumn, isDescending: Bool
    ) -> [SubscriptionItem] {
        let calculator = workspace.calculator(for: workspace.visibleSubscriptions)
        let rows = subscriptions.map { item($0, calculator) }
            .filter { $0.matches(query) }
            .sorted { $0.precedes($1, by: column) }
        return isDescending ? rows.reversed() : rows
    }

    private var subscriptions: [Subscription] {
        guard let kind else { return workspace.visibleSubscriptions }
        let base = workspace.library.preferences.baseCurrency
        return workspace.visibleSubscriptions.filter {
            kind.includes($0, on: workspace.today, base: base)
        }
    }

    private func item(
        _ subscription: Subscription, _ calculator: SpendingCalculator
    ) -> SubscriptionItem {
        let price = subscription.share(on: workspace.today)
        let category = workspace.library.category(subscription.categoryID)
        let phase = subscription.phase(on: workspace.today)
        return SubscriptionItem(
            subscription: subscription, price: price,
            next: subscription.nextCharge(from: workspace.today)?.day,
            category: labels.category(category),
            categoryColorHex: category?.colorHex ?? DuesCore.Category.defaultColorHex,
            phase: phase, cycle: labels.cycle(subscription.cycle), phaseLabel: labels.phase(phase),
            comparableAmount: calculator.rates.convert(price, to: calculator.currency)?.minorUnits
                ?? 0)
    }
}
