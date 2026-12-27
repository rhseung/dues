import DuesCore
import DuesData
import Foundation
import Testing

func day(_ iso: String) throws -> CalendarDay { try #require(CalendarDay(iso: iso)) }

func won(_ amount: Int64) -> Money { Money(minorUnits: amount, currency: .krw) }

func draft(
    _ name: String = "Netflix", _ price: Money = won(17_000), start: String = "2026-01-09"
) throws -> SubscriptionDraft {
    SubscriptionDraft(name: name, price: price, cycle: .monthly, startDay: try day(start))
}

func temporaryDirectory() -> URL {
    .temporaryDirectory.appending(path: "dues-tests/\(UUID().uuidString)")
}

func makeStore() throws -> DuesStore { try DuesStore(directory: temporaryDirectory()) }
