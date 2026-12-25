import Foundation

public struct Money: Hashable, Sendable {
    public let minorUnits: Int64
    public let currency: CurrencyCode

    public init(minorUnits: Int64, currency: CurrencyCode) {
        self.minorUnits = minorUnits
        self.currency = currency
    }

    /// 통화의 최소 단위보다 작은 금액이거나 저장할 수 있는 범위를 넘으면 `nil`.
    public init?(_ amount: Decimal, _ currency: CurrencyCode) {
        let money = Money(rounding: amount, currency)
        guard let money, money.amount == amount else { return nil }
        self = money
    }

    public init?(rounding amount: Decimal, _ currency: CurrencyCode) {
        let scaled = amount * pow(Decimal(10), currency.minorUnitDigits)
        guard let units = scaled.roundedToInteger else { return nil }
        self.init(minorUnits: units, currency: currency)
    }

    public static func zero(_ currency: CurrencyCode) -> Money {
        Money(minorUnits: 0, currency: currency)
    }

    public var amount: Decimal {
        Decimal(minorUnits) / pow(Decimal(10), currency.minorUnitDigits)
    }

    /// 똑같이 나눈 한 사람의 몫. 최소 단위에서 반올림한다.
    public func divided(by people: Int) -> Money {
        Money(rounding: amount / Decimal(max(people, 1)), currency) ?? self
    }

    /// 지역 설정과 무관한 표기. JSON 출력과 CSV에 쓴다. 예: `120.00`, `17000`.
    public var plainText: String {
        let digits = currency.minorUnitDigits
        let sign = minorUnits < 0 ? "-" : ""
        let units = String(minorUnits.magnitude)
        guard digits > 0 else { return sign + units }
        let padded = String(repeating: "0", count: max(0, digits + 1 - units.count)) + units
        return sign + padded.dropLast(digits) + "." + padded.suffix(digits)
    }
}

extension Decimal {
    /// 반올림한 정수. `Int64`로 나타낼 수 없으면 `nil`.
    var roundedToInteger: Int64? {
        guard isFinite else { return nil }
        var source = self
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, 0, .plain)
        return Int64(NSDecimalNumber(decimal: rounded).stringValue)
    }

    // Decimal(string:)은 "12abc"에서 12를 돌려준다. 금액 입력은 전체가 숫자여야 한다.
    public init?(strict text: String) {
        guard text.wholeMatch(of: /-?[0-9]+(\.[0-9]+)?/) != nil else { return nil }
        self.init(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}
