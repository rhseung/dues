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

public struct SpendingCalculator: Sendable {
    public let subscriptions: [Subscription]
    public let rates: ExchangeRates
    public let currency: CurrencyCode

    public init(subscriptions: [Subscription], rates: ExchangeRates, currency: CurrencyCode) {
        self.subscriptions = subscriptions
        self.rates = rates
        self.currency = currency
    }

    public func charges(in days: ClosedRange<CalendarDay>) -> [Charge] {
        subscriptions.flatMap { $0.charges(in: days) }.sorted { $0.day < $1.day }
    }

    public func total(of charges: some Sequence<Charge>) -> Total {
        total(of: charges.map(\.price))
    }

    public func largest(of charges: some Sequence<Charge>) -> Charge? {
        charges.max { comparable($0) < comparable($1) }
    }

    public func spent(on subscription: Subscription, through today: CalendarDay) -> Total {
        guard subscription.firstChargeDay <= today else { return Total(currency: currency) }
        return total(of: subscription.charges(in: subscription.firstChargeDay...today))
    }

    /// 활성 구독과 체험 중인 구독을 한 달 기준으로 바꾼 합계.
    public func monthlyEquivalent(on today: CalendarDay) -> Total {
        total(
            of: subscriptions.filter { [.active, .trial].contains($0.phase(on: today)) }
                .map { $0.monthlyEquivalent(on: today) })
    }

    public func year(_ year: Int) -> YearlySpending {
        let months = (1...12).map { YearMonth(uncheckedYear: year, month: $0) }
        let charges = months.map { self.charges(in: $0.days) }
        let all = charges.flatMap(\.self)
        let owners = Dictionary(
            subscriptions.map { ($0.id, $0.categoryID) }, uniquingKeysWith: { first, _ in first })
        let shares = Dictionary(grouping: all) { owners[$0.subscriptionID].flatMap(\.self) }
            .map {
                CategorySpending(
                    categoryID: $0.key, total: total(of: $0.value),
                    subscriptionIDs: Set($0.value.map(\.subscriptionID)))
            }
            .filter { $0.total.money.minorUnits > 0 }
            .sorted { $0.total.money.minorUnits > $1.total.money.minorUnits }
        return YearlySpending(
            year: year,
            months: zip(months, charges).map {
                MonthlySpending(month: $0, total: total(of: $1), largest: largest(of: $1))
            },
            total: total(of: all), categories: shares)
    }

    private func total(of prices: [Money]) -> Total {
        prices.reduce(into: Total(currency: currency)) { $0.add($1, using: rates) }
    }

    private func comparable(_ charge: Charge) -> Int64 {
        rates.convert(charge.price, to: currency)?.minorUnits ?? 0
    }
}

public struct MonthlySpending: Hashable, Sendable {
    public let month: YearMonth
    public let total: Total
    public let largest: Charge?
}

public struct CategorySpending: Hashable, Sendable {
    public let categoryID: UUID?
    public let total: Total
    public let subscriptionIDs: Set<UUID>
}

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
        let before = previous.total.money.minorUnits
        guard before > 0 else { return nil }
        let ratio = Decimal(total.money.minorUnits - before) * 100 / Decimal(before)
        return ratio.roundedToInteger.map(Int.init)
    }
}

extension CategorySpending {
    public func percent(of year: YearlySpending) -> Int {
        let whole = year.total.money.minorUnits
        guard whole > 0 else { return 0 }
        let ratio = Decimal(total.money.minorUnits) * 100 / Decimal(whole)
        return ratio.roundedToInteger.map(Int.init) ?? 0
    }
}
