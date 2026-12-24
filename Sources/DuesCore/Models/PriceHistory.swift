import Foundation

public struct PriceChange: Hashable, Sendable {
    public let effectiveDay: CalendarDay
    public let price: Money

    public init(effectiveDay: CalendarDay, price: Money) {
        self.effectiveDay = effectiveDay
        self.price = price
    }
}

public struct PriceHistory: Hashable, Sendable {
    public let initial: Money
    public let changes: [PriceChange]

    /// 같은 날짜의 변경이 여럿이면 뒤에 온 것이 이긴다.
    public init(initial: Money, changes: [PriceChange] = []) {
        self.initial = initial
        var byDay: [CalendarDay: PriceChange] = [:]
        for change in changes { byDay[change.effectiveDay] = change }
        self.changes = byDay.values.sorted { $0.effectiveDay < $1.effectiveDay }
    }

    public func price(on day: CalendarDay) -> Money {
        changes.last { $0.effectiveDay <= day }?.price ?? initial
    }
}
