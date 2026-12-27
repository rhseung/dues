import Foundation

public struct YearlySpending: Hashable, Sendable {
    public let year: Int
    public let months: [MonthlySpending]
    public let total: Total
    public let categories: [CategorySpending]

    public var monthlyAverage: Money {
        Money(rounding: total.money.amount / 12, total.money.currency)
            ?? .zero(total.money.currency)
    }

    /// `previous` 대비 증감을 정수 퍼센트로. 비교할 지출이 없으면 `nil`.
    public func growthPercent(over previous: YearlySpending) -> Int? {
        total.money.growthPercent(over: previous.total.money)
    }
}
