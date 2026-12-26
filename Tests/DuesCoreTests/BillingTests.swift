import DuesCore
import Foundation
import Testing

@Suite struct BillingTests {
    @Test func day31MovesToMonthEndAndComesBack() throws {
        let subscription = try makeSubscription(start: "2026-01-31")
        #expect(
            try chargeDays(subscription, "2026-01-01", "2026-05-31")
                == ["2026-01-31", "2026-02-28", "2026-03-31", "2026-04-30", "2026-05-31"])
    }

    @Test func leapDayYearlyChargeReturnsOnLeapYears() throws {
        let subscription = try makeSubscription(cycle: .yearly, start: "2024-02-29")
        #expect(
            try chargeDays(subscription, "2024-01-01", "2028-12-31")
                == ["2024-02-29", "2025-02-28", "2026-02-28", "2027-02-28", "2028-02-29"])
    }

    @Test func firstChargeIsWhenTrialEnds() throws {
        let subscription = try makeSubscription(start: "2026-12-01", trialEnd: "2026-12-31")
        #expect(
            try chargeDays(subscription, "2026-12-01", "2027-02-28")
                == ["2026-12-31", "2027-01-31", "2027-02-28"])
        #expect(subscription.phase(on: try day("2026-12-30")) == .trial)
        #expect(subscription.phase(on: try day("2026-12-31")) == .active)
    }

    @Test func weeklyAndDailyCyclesCountFromStart() throws {
        let weekly = try makeSubscription(cycle: .every(2, .week), start: "2026-12-20")
        #expect(
            try chargeDays(weekly, "2027-01-01", "2027-01-31") == [
                "2027-01-03", "2027-01-17", "2027-01-31",
            ])
        let daily = try makeSubscription(cycle: .every(10, .day), start: "2026-12-25")
        #expect(try chargeDays(daily, "2027-01-01", "2027-01-20") == ["2027-01-04", "2027-01-14"])
    }

    @Test func oneTimeChargeHappensOnce() throws {
        let subscription = try makeSubscription(cycle: .once, start: "2026-12-25")
        #expect(try chargeDays(subscription, "2020-01-01", "2030-01-01") == ["2026-12-25"])
        #expect(subscription.nextCharge(from: try day("2026-12-26")) == nil)
        #expect(subscription.phase(on: try day("2026-12-25")) == .active)
        #expect(subscription.phase(on: try day("2026-12-26")) == .ended)
    }

    @Test func cancelingKeepsPastChargesOnly() throws {
        let canceled = Subscription.Status.canceled(on: try day("2026-03-15"))
        let subscription = try makeSubscription(start: "2026-01-15", status: canceled)
        #expect(
            try chargeDays(subscription, "2026-01-01", "2026-12-31")
                == ["2026-01-15", "2026-02-15", "2026-03-15"])
        #expect(subscription.nextCharge(from: try day("2026-03-16")) == nil)
    }

    @Test func endDayIsInclusive() throws {
        let subscription = try makeSubscription(start: "2026-01-15", end: "2026-02-15")
        #expect(
            try chargeDays(subscription, "2026-01-01", "2026-12-31") == [
                "2026-01-15", "2026-02-15",
            ])
    }

    @Test func paidPeriodStaysActiveAfterTheLastCharge() throws {
        let yearly = try makeSubscription(cycle: .yearly, start: "2026-05-29", end: "2026-12-26")
        #expect(yearly.nextCharge(from: try day("2026-12-26")) == nil)
        #expect(yearly.phase(on: try day("2026-12-26")) == .active)
        #expect(yearly.phase(on: try day("2027-05-28")) == .active)
        #expect(yearly.phase(on: try day("2027-05-29")) == .ended)
        #expect(yearly.phase(on: try day("2028-01-01")) == .ended)

        let monthEnd = try makeSubscription(start: "2026-01-31", end: "2026-02-28")
        #expect(monthEnd.phase(on: try day("2026-03-30")) == .active)
        #expect(monthEnd.phase(on: try day("2026-03-31")) == .ended)
    }

    @Test func trialEndingWithoutAChargeIsEnded() throws {
        let subscription = try makeSubscription(
            start: "2026-12-01", trialEnd: "2026-12-31", end: "2026-12-20")
        #expect(subscription.phase(on: try day("2026-12-30")) == .trial)
        #expect(subscription.phase(on: try day("2026-12-31")) == .ended)
        #expect(subscription.phase(on: try day("2027-01-01")) == .ended)
    }

    @Test(arguments: [
        ("2026-12-24", "2027-01-09"), ("2027-01-09", "2027-01-09"), ("2020-01-01", "2026-12-09"),
    ])
    func nextChargeIncludesToday(today: String, expected: String) throws {
        let subscription = try makeSubscription(start: "2026-12-09")
        #expect(subscription.nextCharge(from: try day(today))?.day.iso == expected)
    }

    @Test func everyRangeMatchesCountingFromTheStart() throws {
        let cycles: [BillingCycle] = [
            .monthly, .yearly, .every(3, .month), .every(1, .week), .every(45, .day),
        ]
        for cycle in cycles {
            let subscription = try makeSubscription(cycle: cycle, start: "2024-01-31")
            let all = subscription.charges(in: try day("2024-01-31")...day("2029-12-31"))
            var from = try day("2024-01-01")
            while from < (try day("2028-12-31")) {
                let through = from.adding(days: 40)
                let direct = subscription.charges(in: from...through)
                #expect(direct == all.filter { (from...through).contains($0.day) })
                #expect(
                    subscription.nextCharge(from: from)?.day == all.first { $0.day >= from }?.day)
                from = from.adding(days: 13)
            }
        }
    }

    @Test func chargesUseThePriceOfTheirDay() throws {
        let change = PriceChange(effectiveDay: try day("2026-02-09"), price: won(17_000))
        let subscription = try makeSubscription(
            price: won(13_500), changes: [change], start: "2026-01-09")
        let prices = subscription.charges(in: try day("2026-01-01")...day("2026-03-31"))
            .map(\.price.minorUnits)
        #expect(prices == [13_500, 17_000, 17_000])
    }

    @Test func monthlyEquivalentSpreadsLongCycles() throws {
        let today = try day("2026-12-25")
        let yearly = try makeSubscription(
            price: Money(minorUnits: 12_000, currency: .usd), cycle: .yearly, start: "2026-01-01")
        #expect(yearly.monthlyEquivalent(on: today).plainText == "10.00")
        let weekly = try makeSubscription(
            price: won(7_000), cycle: .every(1, .week), start: "2026-01-01")
        #expect(weekly.monthlyEquivalent(on: today) == won(30_437))
        let once = try makeSubscription(cycle: .once, start: "2026-01-01")
        #expect(once.monthlyEquivalent(on: today) == won(0))
    }
}
