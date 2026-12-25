import DuesCore
import Foundation
import Testing

@Suite struct ModelTests {
    @Test func dayArithmeticMatchesFoundationCalendar() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let start = try day("1999-12-25")
        let base = start.date(in: .gmt)
        for offset in stride(from: -800, through: 40_000, by: 7) {
            let date = try #require(calendar.date(byAdding: .day, value: offset, to: base))
            let moved = start.adding(days: offset)
            #expect(moved == CalendarDay(date, in: .gmt))
            #expect(start.days(until: moved) == offset)
            #expect(moved.weekdayFromMonday == (calendar.component(.weekday, from: date) + 5) % 7)
        }
    }

    @Test func dayDependsOnTimeZoneOnlyWhenReadFromADate() throws {
        let instant = Date(timeIntervalSince1970: 1_798_133_400)  // 2026-12-24T16:50:00Z
        #expect(CalendarDay(instant, in: .gmt).iso == "2026-12-24")
        let seoul = try #require(TimeZone(identifier: "Asia/Seoul"))
        #expect(CalendarDay(instant, in: seoul).iso == "2026-12-25")
    }

    @Test(arguments: ["2026-02-29", "2026-13-01", "2026-1-01", "2026-00-10", "오늘", ""])
    func invalidDaysAreRejected(text: String) {
        #expect(CalendarDay(iso: text) == nil)
    }

    @Test func monthsCrossYears() throws {
        #expect(try month("2026-12").adding(months: 1).iso == "2027-01")
        #expect(try month("2026-01").adding(months: -1).iso == "2025-12")
        #expect(try month("2026-03").adding(months: -27).iso == "2023-12")
    }

    @Test func moneyKeepsExactMinorUnits() throws {
        let cents = try #require(Money(Decimal(strict: "0.07") ?? 0, .usd))
        #expect(cents.minorUnits == 7)
        #expect(cents.plainText == "0.07")
        #expect(Money(minorUnits: -1_234, currency: .usd).plainText == "-12.34")
        #expect(won(17_000).plainText == "17000")
        #expect(Money(1.5, .krw) == nil)
        #expect(Money(Decimal(strict: "0.001") ?? 0, .usd) == nil)
        #expect(Money(Decimal(strict: "99999999999999999999") ?? 0, .krw) == nil)
    }

    @Test(arguments: ["12abc", "1,000", "", " 1", "1.", "NaN"])
    func partialNumbersAreRejected(text: String) {
        #expect(Decimal(strict: text) == nil)
    }

    @Test(arguments: ["once", "1month", "2week", "45day", "3year"])
    func cycleTextRoundTrips(text: String) {
        #expect(BillingCycle(text: text)?.text == text)
    }

    @Test(arguments: ["0month", "month", "1.5month", "1000day", "1fortnight"])
    func invalidCyclesAreRejected(text: String) {
        #expect(BillingCycle(text: text) == nil)
    }

    @Test func lastPriceChangeOfADayWins() throws {
        let today = try day("2026-12-25")
        let history = PriceHistory(
            initial: won(1),
            changes: [
                PriceChange(effectiveDay: today, price: won(2)),
                PriceChange(effectiveDay: today, price: won(3)),
            ])
        #expect(history.changes.count == 1)
        #expect(history.price(on: today) == won(3))
        #expect(history.price(on: today.adding(days: -1)) == won(1))
    }
}

@Suite struct WebAddressTests {
    @Test func acceptsWhatPeopleType() {
        #expect(
            URL(webAddress: " netflix.com/cancel ")?.absoluteString == "https://netflix.com/cancel")
        #expect(URL(webAddress: "http://example.com")?.absoluteString == "http://example.com")
        for bad in ["", "넷플릭스", "netflix", "ftp://example.com", "javascript:alert(1)"] {
            #expect(URL(webAddress: bad) == nil, "\(bad)")
        }
    }
}

@Suite struct SubscriptionKindTests {
    private func kinds(_ subscription: Subscription) throws -> [SubscriptionKind] {
        let today = try day("2026-12-25")
        return SubscriptionKind.allCases.filter {
            $0.includes(subscription, on: today, base: .krw)
        }
    }

    @Test func subscriptionsFallIntoEveryMatchingKind() throws {
        #expect(try kinds(makeSubscription(start: "2026-01-09")) == [.thisMonth])
        #expect(
            try kinds(makeSubscription(start: "2026-12-20", trialEnd: "2027-01-05")) == [.trial])
        var shared = try makeSubscription(
            price: Money(minorUnits: 9_900, currency: .usd), cycle: .yearly, start: "2026-03-01")
        shared.people = 4
        #expect(try kinds(shared) == [.yearly, .foreign, .shared])
        #expect(
            try kinds(makeSubscription(cycle: .every(12, .month), start: "2026-03-01"))
                == [.yearly])
    }

    @Test func stoppedSubscriptionsLeaveTheOtherKinds() throws {
        let stopped = try makeSubscription(
            cycle: .yearly, start: "2026-03-01", status: .canceled(on: day("2026-05-01")))
        #expect(try kinds(stopped) == [.stopped])
        let paidThisMonth = try makeSubscription(
            start: "2026-01-09", status: .archived(on: day("2026-12-10")))
        #expect(try kinds(paidThisMonth) == [.thisMonth, .stopped])
    }
}
