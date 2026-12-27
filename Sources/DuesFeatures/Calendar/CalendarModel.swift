import DuesCore
import DuesData

/// 달력에 보이는 결제. 고른 목록의 구독만 센다.
@MainActor
public struct CalendarModel {
    private let workspace: Workspace

    public init(in workspace: Workspace) { self.workspace = workspace }

    public func charges(in month: YearMonth) -> MonthCharges {
        let calculator = calculator
        let charges = calculator.charges(in: month.days)
        return MonthCharges(month, charges, total: calculator.total(of: charges))
    }

    public func charges(on day: CalendarDay) -> [Charge] { calculator.charges(in: day...day) }

    public func total(of charges: [Charge]) -> Total { calculator.total(of: charges) }

    private var calculator: SpendingCalculator {
        workspace.calculator(for: workspace.visibleSubscriptions)
    }
}
