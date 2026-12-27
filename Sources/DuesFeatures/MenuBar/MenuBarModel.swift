import DuesCore
import DuesData

/// 메뉴 막대에 보이는 결제. 메인 창에서 고른 목록과 상관없이 모든 구독을 센다.
@MainActor
public struct MenuBarModel {
    private let workspace: Workspace

    public init(in workspace: Workspace) { self.workspace = workspace }

    public var month: YearMonth { workspace.today.yearMonth }

    /// 오늘부터 이번 달 말까지 낼 금액.
    public var remaining: Total { total(in: workspace.today...month.lastDay) }

    public var monthTotal: Total { total(in: month.days) }

    /// 앞으로 1년 안의 결제를 가까운 날부터.
    public func upcoming(_ count: Int) -> [Upcoming] {
        let days = workspace.today...workspace.today.adding(days: 366)
        return calculator.charges(in: days).lazy
            .compactMap { charge in
                workspace.library.subscription(charge.subscriptionID).map {
                    Upcoming(charge: charge, subscription: $0)
                }
            }
            .prefix(count).map(\.self)
    }

    private func total(in days: ClosedRange<CalendarDay>) -> Total {
        let calculator = calculator
        return calculator.total(of: calculator.charges(in: days))
    }

    private var calculator: SpendingCalculator {
        workspace.calculator(for: workspace.library.subscriptions)
    }
}
