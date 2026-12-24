import DuesCore
import Foundation
import Testing

func day(_ iso: String) throws -> CalendarDay { try #require(CalendarDay(iso: iso)) }

func month(_ iso: String) throws -> YearMonth { try #require(YearMonth(iso: iso)) }

func won(_ amount: Int64) -> Money { Money(minorUnits: amount, currency: .krw) }

func makeSubscription(
    _ name: String = "Netflix", price: Money = won(17_000), changes: [PriceChange] = [],
    cycle: BillingCycle = .monthly, start: String, trialEnd: String? = nil, end: String? = nil,
    status: Subscription.Status = .active, categoryID: UUID? = nil
) throws -> Subscription {
    Subscription(
        id: UUID(), name: name, prices: PriceHistory(initial: price, changes: changes),
        cycle: cycle, startDay: try day(start), trialEndDay: try trialEnd.map(day),
        endDay: try end.map(day), status: status, categoryID: categoryID)
}

func chargeDays(_ subscription: Subscription, _ from: String, _ through: String) throws -> [String]
{
    subscription.charges(in: try day(from)...day(through)).map(\.day.iso)
}
