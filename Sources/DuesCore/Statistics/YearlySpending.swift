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

    /// 그해에 한 번이라도 결제하는 구독 수.
    public var subscriptionCount: Int {
        categories.reduce(into: Set<UUID>()) { $0.formUnion($1.subscriptionIDs) }.count
    }

    /// 달을 고르기 전에 보여 줄 자리. 올해면 이번 달, 다른 해면 가장 많이 쓴 달이다.
    public func initialMonth(today: CalendarDay) -> Int {
        if year == today.year { return today.month - 1 }
        let amounts = months.map(\.total.money.minorUnits)
        return amounts.indices.max { amounts[$0] < amounts[$1] } ?? 0
    }
}
