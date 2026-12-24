import Foundation

public struct MoneyFormat: Hashable, Sendable {
    public var locale: Locale
    public var hidesDecimals: Bool
    /// `₩162,000` 대신 `₩16.2만`.
    public var abbreviates: Bool

    public init(locale: Locale, hidesDecimals: Bool = false, abbreviates: Bool = false) {
        self.locale = locale
        self.hidesDecimals = hidesDecimals
        self.abbreviates = abbreviates
    }

    public func string(_ money: Money) -> String {
        let code = money.currency.rawValue
        let style = Decimal.FormatStyle.Currency(code: code, locale: locale)
            .presentation(.narrow)
        if abbreviates, money.amount.magnitude >= 10_000 {
            return money.amount.formatted(
                style.notation(.compactName).precision(.fractionLength(0...1)))
        }
        // 0보다 큰 금액이 0으로 보이지 않게 한다.
        let hides = hidesDecimals && (money.minorUnits == 0 || money.amount.magnitude >= 1)
        let digits = hides ? 0 : money.currency.minorUnitDigits
        return money.amount.formatted(
            style.precision(.fractionLength(digits)).rounded(rule: .toNearestOrAwayFromZero))
    }
}
