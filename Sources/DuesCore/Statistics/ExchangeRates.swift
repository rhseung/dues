import Foundation

/// `base` 1단위의 다른 통화 값.
public struct ExchangeRates: Hashable, Sendable {
    public let base: CurrencyCode
    public let rates: [CurrencyCode: Decimal]

    public init(base: CurrencyCode, rates: [CurrencyCode: Decimal]) {
        self.base = base
        self.rates = rates.filter { $0.value > 0 }
    }

    public func convert(_ money: Money, to target: CurrencyCode) -> Money? {
        guard money.currency != target else { return money }
        guard let from = rate(money.currency), let to = rate(target) else { return nil }
        return Money(rounding: money.amount * to / from, target)
    }

    private func rate(_ currency: CurrencyCode) -> Decimal? {
        currency == base ? 1 : rates[currency]
    }
}
