import DuesData
import Observation

/// 메뉴, 단축키, 메뉴 막대가 함께 움직이는 메인 창의 상태.
@Observable
final class Navigation {
    enum Mode: CaseIterable { case calendar, table, stats }

    var mode = Mode.calendar
    var month: YearMonth
    var sheet: Sheet?
    var query = ""
    var isSearching = false
    var kind: SubscriptionKind?
    var chart = Chart.year

    enum Chart { case year, category }

    #if os(iOS)
        /// 아이폰에서 캘린더 위로 넘어가는 화면.
        var page: Page?

        enum Page: Hashable { case list, stats, settings }
    #endif

    init(month: YearMonth) { self.month = month }
}
