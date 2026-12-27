import DuesCore
import DuesData
import Observation

/// 통계 화면의 상태.
@MainActor @Observable
public final class StatsModel {
    /// 고르기 전에는 올해를 보여 준다.
    private var chosenYear: Int?

    private let workspace: Workspace

    public init(in workspace: Workspace) { self.workspace = workspace }

    public var year: Int {
        get { chosenYear ?? workspace.today.year }
        set { chosenYear = newValue }
    }

    /// 고를 수 있는 해. 첫 구독을 시작한 해부터 내년까지, 최근 해가 먼저 온다.
    public var years: [Int] {
        let current = workspace.today.year
        let first = workspace.visibleSubscriptions.map(\.startDay.year).min() ?? current
        return (min(first, current)...current + 1).reversed()
    }

    public var spending: YearlySpending { calculator.year(year) }

    /// 지난해 대비 증감 퍼센트. 비교할 지출이 없으면 `nil`.
    public func growthPercent(of spending: YearlySpending) -> Int? {
        spending.growthPercent(over: calculator.year(spending.year - 1))
    }

    /// 아직 끝나지 않은 해는 앞으로 낼 금액까지 더한 예측이다.
    public func isForecast(_ spending: YearlySpending) -> Bool {
        spending.year >= workspace.today.year
    }

    /// 카테고리가 없는 구독이면 `nil`.
    public func category(of share: CategorySpending) -> DuesCore.Category? {
        workspace.library.category(share.categoryID)
    }

    private var calculator: SpendingCalculator {
        workspace.calculator(for: workspace.visibleSubscriptions)
    }
}
