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
