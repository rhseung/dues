import Foundation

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

    /// 활성 구독과 체험 중인 구독을 한 달 기준으로 바꾼 합계. 더 낼 돈이 없는 구독은 뺀다.
    public func monthlyEquivalent(on today: CalendarDay) -> Total {
        let paying = subscriptions.filter {
            $0.phase(on: today).isRunning && $0.nextCharge(from: today) != nil
        }
        return total(of: paying.map { $0.monthlyEquivalent(on: today) })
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
