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

extension PriceHistory {
    /// `day`부터 `price`를 낸다. 그 전에 결제된 적이 없으면 기록을 남기지 않고 처음 가격을 고친다.
    public func setting(
        _ price: Money, from day: CalendarDay, firstChargeDay: CalendarDay
    ) -> PriceHistory {
        let later = changes.filter { $0.effectiveDay > day }
        guard firstChargeDay < day else {
            return PriceHistory(initial: price, changes: later).normalized
        }
        let earlier = changes.filter { $0.effectiveDay < day }
        return PriceHistory(
            initial: initial,
            changes: earlier + [PriceChange(effectiveDay: day, price: price)] + later
        ).normalized
    }

    public func removingChange(on day: CalendarDay) -> PriceHistory {
        PriceHistory(initial: initial, changes: changes.filter { $0.effectiveDay != day })
            .normalized
    }

    /// 앞 가격과 같은 변경은 기록이 아니다.
    private var normalized: PriceHistory {
        var last = initial
        let kept = changes.filter { change in
            defer { last = change.price }
            return change.price != last
        }
        return PriceHistory(initial: initial, changes: kept)
    }
}
