import Foundation

/// 여러 통화의 결제를 한 통화로 더한 값.
public struct Total: Hashable, Sendable {
    public private(set) var money: Money
    /// 환율이 없어 합계에서 빠진 통화. 비어 있지 않으면 합계는 실제보다 작다.
    public private(set) var missingRates: Set<CurrencyCode> = []

    init(currency: CurrencyCode) { money = .zero(currency) }

    mutating func add(_ other: Money, using rates: ExchangeRates) {
        guard let converted = rates.convert(other, to: money.currency) else {
            missingRates.insert(other.currency)
            return
        }
        money = Money(
            minorUnits: money.minorUnits + converted.minorUnits, currency: money.currency)
    }
}
