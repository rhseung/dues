import DuesData
import Foundation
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
    /// 통계에서 고른 해. `nil`이면 올해다.
    var statsYear: Int?

    enum Chart { case year, category }

    #if os(iOS)
        /// 아이폰에서 통계가 캘린더 위에 열려 있는지. 아이패드에서는 `mode`가 정한다.
        var showsStats = false
    #endif

    #if os(macOS)
        /// 메인 창을 열어 달라는 요청. 창을 여는 동작은 화면만 할 수 있어서 메뉴 막대의 아이콘이 받는다.
        var wantsWindow = false
    #endif

    init(month: YearMonth) { self.month = month }

    /// 알림에서 구독을 연다. 적고 있던 내용이 사라지지 않게 편집 화면은 닫지 않는다.
    func show(_ id: UUID) {
        if sheet?.isEditing != true { sheet = .detail(id) }
        #if os(macOS)
            wantsWindow = true
        #endif
    }
}
