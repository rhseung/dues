import DuesCore
import DuesData
import Foundation
import Testing

@Suite struct StoreTests {
    @Test func everyFieldSurvivesReopening() throws {
        let directory = temporaryDirectory()
        var input = try draft("iCloud+", Money(minorUnits: 299, currency: .usd))
        input.cycle = .every(3, .month)
        input.trialEndDay = try day("2026-02-01")
        input.endDay = try day("2027-02-01")
        input.listID = Defaults.lists[1].id
        input.categoryID = Defaults.categories[2].id
        input.paymentMethodID = UUID()
        input.icon = ServiceIcon(
            symbol: "☁️", colorHex: "0A84FF", image: Data([1, 2, 3]))
        input.reminder = .daysBefore(3)
        input.notes = "가족과 나눠 씀"
        input.cancelURL = URL(string: "https://example.com/cancel")
        input.people = 4
        input.plannedCancelDay = try day("2026-12-30")
        let saved = try DuesStore(directory: directory).add(input)
        let library = try DuesStore(directory: directory).library()
        #expect(library.subscriptions == [saved])
        #expect(SubscriptionDraft(saved, on: try day("2026-01-09")) == input)
    }

    @Test func sameNameAndStartDayIsAConflict() throws {
        let store = try makeStore()
        let first = try store.add(try draft())
        #expect(
            throws: StoreError.duplicate(
                name: "Netflix", startDay: first.startDay, existing: first.id)
        ) { try store.add(try draft(" Netflix ")) }
        try store.add(try draft(), allowDuplicate: true)
        #expect(try store.library().subscriptions.count == 2)
    }

    @Test func dryRunChangesNothing() throws {
        let store = try makeStore()
        try store.add(try draft("시험"), dryRun: true)
        #expect(try store.library().subscriptions.isEmpty)
        let saved = try store.add(try draft())
        let today = try day("2026-12-25")
        try store.setStatus(saved.id, to: .canceled(on: today), dryRun: true)
        try store.delete(saved.id, dryRun: true)
        #expect(try store.library().subscriptions == [saved])
    }

    @Test func newPriceKeepsTheOldOneInHistory() throws {
        let store = try makeStore()
        let saved = try store.add(try draft(price: 13_500))
        let today = try day("2026-07-01")
        var edit = SubscriptionDraft(saved, on: today)
        edit.price = won(17_000)
        try store.update(saved.id, with: edit, today: today)
        let prices = try #require(try store.library().subscriptions.first?.prices)
        #expect(prices.initial == won(13_500))
        #expect(prices.changes == [PriceChange(effectiveDay: today, price: won(17_000))])

        edit.price = won(13_500)
        try store.update(saved.id, with: edit, today: today)
        #expect(try store.library().subscriptions.first?.prices.changes == [])
    }

    @Test func fixingThePriceBeforeAnyChargeLeavesNoHistory() throws {
        let store = try makeStore()
        let saved = try store.add(try draft(start: "2026-12-31"))
        let today = try day("2026-12-25")
        var edit = SubscriptionDraft(saved, on: today)
        edit.price = won(20_000)
        let updated = try store.update(saved.id, with: edit, today: today)
        #expect(updated.prices == PriceHistory(initial: won(20_000)))
    }

    @Test func movingAFutureStartToThePastUsesTheNewPriceForPastCharges() throws {
        let store = try makeStore()
        let saved = try store.add(try draft("Netflix", won(13_500), start: "2026-12-31"))
        let today = try day("2026-12-25")
        var edit = SubscriptionDraft(saved, on: today)
        edit.price = won(17_000)
        edit.startDay = try day("2026-10-09")
        let updated = try store.update(saved.id, with: edit, today: today)
        #expect(updated.prices == PriceHistory(initial: won(17_000)))
        #expect(
            updated.charges(in: try day("2026-10-01")...today).map(\.price)
                == [won(17_000), won(17_000), won(17_000)])
    }

    @Test func deletingRemovesPriceHistoryToo() throws {
        let store = try makeStore()
        let saved = try store.add(try draft())
        try store.setPrice(saved.id, won(20_000), from: try day("2026-05-01"))
        try store.delete(saved.id)
        #expect(try store.library().subscriptions.isEmpty)
        #expect(throws: StoreError.notFound(saved.id)) { try store.delete(saved.id) }
        try store.add(try draft(), id: saved.id)
        #expect(try store.library().subscriptions.first?.prices.changes == [])
    }

    @Test func invalidDraftsAreRejected() throws {
        let store = try makeStore()
        var bad = try draft("  ", won(-1))
        bad.endDay = try day("2025-01-01")
        bad.people = 0
        #expect(
            throws: StoreError.invalid([.emptyName, .negativePrice, .endsBeforeStart, .badPeople])
        ) {
            try store.add(bad)
        }
    }

    @Test func builtInGroupsCanBeRenamedAndRemoved() throws {
        let store = try makeStore()
        #expect(try store.library().lists.map(\.name) == ["개인", "업무"])
        #expect(try store.library().categories.count == 7)
        var personal = Defaults.lists[0]
        personal.name = "우리 집"
        try store.save(personal)
        try store.save(SubscriptionList(id: UUID(), name: "가족", order: 2))
        try store.removeList(Defaults.lists[1].id)
        #expect(try store.library().lists.map(\.name) == ["우리 집", "가족"])
        #expect(throws: StoreError.emptyName) {
            try store.save(SubscriptionList(id: UUID(), name: " ", order: 3))
        }
    }

    @Test func erasingRestoresDefaults() throws {
        let store = try makeStore()
        try store.add(try draft())
        try store.removeCategory(Defaults.categories[0].id)
        var preferences = Preferences()
        preferences.baseCurrency = .usd
        preferences.favoriteCurrencies = []
        try store.save(preferences)
        #expect(try store.library().preferences == preferences)
        try store.eraseEverything()
        let empty = try makeStore().library()
        #expect(try store.library() == empty)
    }

    @Test func anotherConnectionSeesChangesImmediately() throws {
        let directory = temporaryDirectory()
        let app = try DuesStore(directory: directory)
        let cli = try DuesStore(directory: directory)
        let saved = try app.add(try draft())
        #expect(try cli.library().subscriptions == [saved])
        try cli.setPrice(saved.id, won(1), from: try day("2026-03-01"))
        #expect(try app.library().subscriptions.first?.prices.changes.count == 1)
    }
}

private func draft(price: Int64) throws -> SubscriptionDraft { try draft("Netflix", won(price)) }
