import Foundation

public struct PriceChange: Hashable, Sendable {
    public let effectiveDay: CalendarDay
    public let price: Money

    public init(effectiveDay: CalendarDay, price: Money) {
        self.effectiveDay = effectiveDay
        self.price = price
    }
}
