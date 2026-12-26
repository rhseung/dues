import DuesCore
import Foundation
import Testing

@Suite struct InputTests {
    @Test(arguments: [("17000", 17_000), ("17,000", 17_000), (" 1 000 ", 1_000), ("0", 0)])
    func typedMoneyIgnoresSeparators(text: String, units: Int64) {
        #expect(Money(typed: text, .krw) == won(units))
    }

    @Test(arguments: ["", ",", "만원", "9.99", "12abc"])
    func typedMoneyRejectsWhatIsNotAnAmount(text: String) {
        #expect(Money(typed: text, .krw) == nil)
    }

    @Test func growthNeedsComparableAmounts() {
        #expect(won(17_000).growthPercent(over: won(13_500)) == 26)
        #expect(won(5_000).growthPercent(over: won(10_000)) == -50)
        #expect(won(1_000).growthPercent(over: won(0)) == nil)
        #expect(Money(minorUnits: 999, currency: .usd).growthPercent(over: won(1_000)) == nil)
    }

    @Test func twinIgnoresSpacesAroundTheName() throws {
        let netflix = try makeSubscription(start: "2026-01-09")
        var draft = SubscriptionDraft(netflix, on: try day("2026-01-09"))
        draft.name = " Netflix "
        #expect(draft.twin(in: [netflix]) == netflix)
        draft.startDay = try day("2026-01-10")
        #expect(draft.twin(in: [netflix]) == nil)
    }

    @Test func last4KeepsOnlyTheLastFourDigits() {
        var card = PaymentMethod(id: UUID(), name: "카드", last4: nil, order: 1)
        card.typedLast4 = "1234 5678-9012 3456"
        #expect(card.last4 == "3456")
        card.typedLast4 = "없음"
        #expect(card.last4 == nil)
        #expect(card.typedLast4.isEmpty)
    }
}

@Suite struct PriceTrendTests {
    @Test func entriesRememberThePreviousPrice() throws {
        let dollars = Money(minorUnits: 999, currency: .usd)
        let subscription = try makeSubscription(
            price: won(13_500),
            changes: [
                PriceChange(effectiveDay: day("2026-05-01"), price: won(17_000)),
                PriceChange(effectiveDay: day("2026-08-01"), price: dollars),
            ], start: "2026-01-09")
        let trend = PriceTrend(subscription, on: try day("2026-06-01"))
        #expect(trend.entries.map(\.price) == [won(13_500), won(17_000), dollars])
        #expect(trend.entries.map(\.previous) == [nil, won(13_500), won(17_000)])
        #expect(trend.entries.map(\.difference) == [nil, won(3_500), nil])
        #expect(trend.current == won(17_000))
        #expect(trend.growthPercent == 26)
        // 예정된 변경이 오늘보다 뒤에 있으면 더 잇지 않는다.
        #expect(trend.points == trend.entries)
    }

    @Test func aPriceThatNeverChangedStaysInTheMiddle() throws {
        let today = try day("2026-06-01")
        let trend = PriceTrend(
            try makeSubscription(price: won(10_000), start: "2026-01-09"), on: today)
        #expect(trend.growthPercent == nil)
        #expect(trend.points.map(\.day) == [try day("2026-01-09"), today])
        #expect(trend.range == 5_000...15_000)
        let free = PriceTrend(try makeSubscription(price: won(0), start: "2026-01-09"), on: today)
        #expect(free.range == -1...1)
    }

    @Test func aChangedPriceStartsFromZero() throws {
        let subscription = try makeSubscription(
            price: won(10_000),
            changes: [PriceChange(effectiveDay: day("2026-05-01"), price: won(8_000))],
            start: "2026-01-09")
        let trend = PriceTrend(subscription, on: try day("2026-06-01"))
        #expect(trend.growthPercent == -20)
        #expect(trend.range == 0...10_000)
    }
}
