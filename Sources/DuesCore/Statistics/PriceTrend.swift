import Foundation

/// 가격 기록의 한 줄.
public struct PriceEntry: Identifiable, Hashable, Sendable {
    public let day: CalendarDay
    public let price: Money
    /// 바로 앞의 가격. 처음 가격이면 `nil`.
    public let previous: Money?
    public var id: CalendarDay { day }

    /// 앞 가격과의 차이. 처음 가격이거나 통화가 바뀌었으면 `nil`.
    public var difference: Money? {
        guard let previous, previous.currency == price.currency else { return nil }
        return Money(
            minorUnits: price.minorUnits - previous.minorUnits, currency: price.currency)
    }
}

/// 구독 하나의 가격이 바뀌어 온 과정.
public struct PriceTrend: Hashable, Sendable {
    /// 오래된 가격부터.
    public let entries: [PriceEntry]
    public let current: Money
    /// 처음 가격 대비 증감. 바뀌지 않았거나 비교할 수 없으면 `nil`.
    public let growthPercent: Int?
    /// 그래프의 점. 마지막 가격을 오늘까지 잇는다.
    public let points: [PriceEntry]

    public init(_ subscription: Subscription, on today: CalendarDay) {
        let prices = subscription.prices
        var entries = [PriceEntry(day: subscription.startDay, price: prices.initial, previous: nil)]
        for change in prices.changes {
            entries.append(
                PriceEntry(
                    day: change.effectiveDay, price: change.price, previous: entries.last?.price))
        }
        self.entries = entries
        current = prices.price(on: today)
        growthPercent =
            current == prices.initial ? nil : current.growthPercent(over: prices.initial)
        if let last = entries.last, last.day < today {
            points = entries + [PriceEntry(day: today, price: last.price, previous: last.price)]
        } else {
            points = entries
        }
    }

    /// 그래프의 세로 범위. 가격이 바뀐 적이 없으면 선을 가운데에 둔다. 0에서 시작하면 금액 밑에 붙어 밑줄처럼 보인다.
    public var range: ClosedRange<Decimal> {
        let amounts = points.map(\.price.amount)
        let (low, high) = (amounts.min() ?? 0, amounts.max() ?? 0)
        guard low == high else { return 0...high }
        let margin = max(high / 2, 1)
        return low - margin...high + margin
    }
}
