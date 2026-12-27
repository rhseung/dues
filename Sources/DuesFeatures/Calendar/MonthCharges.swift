import DuesCore

/// 달력 한 달에 그릴 결제.
public struct MonthCharges {
    public let month: YearMonth
    public let total: Total

    private let byDay: [CalendarDay: [Charge]]

    init(_ month: YearMonth, _ charges: [Charge], total: Total) {
        self.month = month
        self.total = total
        byDay = Dictionary(grouping: charges, by: \.day)
    }

    public func charges(on day: CalendarDay) -> [Charge] { byDay[day] ?? [] }
}
