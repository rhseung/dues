import DuesCore
import Foundation
import Testing

@Suite struct SpendingTests {
    let rates = ExchangeRates(base: .usd, rates: [.krw: 1_400, .jpy: 150])

    func calculator(_ subscriptions: [Subscription]) -> SpendingCalculator {
        SpendingCalculator(subscriptions: subscriptions, rates: rates, currency: .krw)
    }

    @Test func monthTotalConvertsAndFindsTheLargest() throws {
        let netflix = try makeSubscription(start: "2026-01-09")
        let notion = try makeSubscription(
            "Notion", price: Money(minorUnits: 2_000, currency: .usd), start: "2026-01-04")
        let yen = try makeSubscription(
            "Yen", price: Money(minorUnits: 300, currency: .jpy), start: "2026-01-05")
        let calculator = calculator([netflix, notion, yen])
        let charges = calculator.charges(in: try month("2026-12").days)
        #expect(charges.map(\.day.day) == [4, 5, 9])
        #expect(calculator.total(of: charges).money == won(28_000 + 2_800 + 17_000))
        #expect(calculator.largest(of: charges)?.subscriptionID == notion.id)
    }

    @Test func missingRateIsReportedInsteadOfGuessed() throws {
        let euro = try makeSubscription(
            price: Money(minorUnits: 999, currency: .eur), start: "2026-01-01")
        let netflix = try makeSubscription(start: "2026-01-09")
        let calculator = calculator([euro, netflix])
        let total = calculator.total(of: calculator.charges(in: try month("2026-12").days))
        #expect(total.money == won(17_000))
        #expect(total.missingRates == [.eur])
    }

    @Test func totalAcrossAPriceChange() throws {
        let change = PriceChange(effectiveDay: try day("2026-07-01"), price: won(15_000))
        let subscription = try makeSubscription(
            price: won(10_000), changes: [change], start: "2026-01-10")
        let year = calculator([subscription]).year(2026)
        #expect(year.total.money == won(6 * 10_000 + 6 * 15_000))
        #expect(year.months[5].total.money == won(10_000))
        #expect(year.months[6].total.money == won(15_000))
        #expect(year.monthlyAverage == won(12_500))
    }

    @Test func spentCountsOnlyChargesThatHappened() throws {
        let subscription = try makeSubscription(start: "2026-10-31")
        let calculator = calculator([subscription])
        #expect(
            calculator.spent(on: subscription, through: try day("2026-12-25")).money == won(34_000))
        #expect(calculator.spent(on: subscription, through: try day("2026-10-30")).money == won(0))
    }

    @Test func yearSplitsByCategoryAndComparesWithLastYear() throws {
        let video = UUID()
        let netflix = try makeSubscription(
            price: won(30_000), start: "2025-07-01", categoryID: video)
        let other = try makeSubscription("기타", price: won(10_000), start: "2026-01-01")
        let calculator = calculator([netflix, other])
        let year = calculator.year(2026)
        #expect(year.categories.map(\.categoryID) == [video, nil])
        #expect(year.categories.map { $0.percent(of: year) } == [75, 25])
        #expect(year.growthPercent(over: calculator.year(2025)) == 167)
        #expect(year.growthPercent(over: calculator.year(2020)) == nil)
    }

    @Test func yearCountsSubscriptionsThatPaidAndStartsAtAMonth() throws {
        let monthly = try makeSubscription(start: "2026-01-09")
        let yearly = try makeSubscription(
            "Yearly", price: won(99_000), cycle: .yearly, start: "2025-05-29", categoryID: UUID())
        let ended = try makeSubscription("Ended", start: "2025-01-01", end: "2025-06-30")
        let year = calculator([monthly, yearly, ended]).year(2026)
        #expect(year.subscriptionCount == 2)
        #expect(year.initialMonth(today: try day("2026-12-25")) == 11)
        #expect(year.initialMonth(today: try day("2027-01-01")) == 4)
    }

    @Test func monthlyEquivalentSkipsStoppedSubscriptions() throws {
        let today = try day("2026-12-25")
        let active = try makeSubscription(start: "2026-01-09")
        let trial = try makeSubscription(start: "2026-12-20", trialEnd: "2027-01-05")
        let canceled = try makeSubscription(start: "2026-01-09", status: .canceled(on: today))
        #expect(
            calculator([active, trial, canceled]).monthlyEquivalent(on: today).money == won(34_000))
    }

    @Test func monthlyEquivalentSkipsSubscriptionsWithNothingLeftToPay() throws {
        let today = try day("2026-12-25")
        let paidUp = try makeSubscription(cycle: .yearly, start: "2026-05-29", end: "2026-12-01")
        #expect(paidUp.phase(on: today) == .active)
        #expect(calculator([paidUp]).monthlyEquivalent(on: today).money == won(0))
    }

    @Test func sharedSubscriptionsCountOnlyMyPart() throws {
        let today = try day("2026-12-25")
        var family = try makeSubscription(start: "2026-11-09")
        family.people = 3
        let calculator = calculator([family])
        let charges = calculator.charges(in: try month("2026-12").days)
        #expect(charges.map(\.price) == [won(5_667)])
        #expect(calculator.spent(on: family, through: today).money == won(11_334))
        #expect(calculator.monthlyEquivalent(on: today).money == won(5_667))
        #expect(family.prices.price(on: today) == won(17_000))
    }
}
