import Foundation
import SwiftData
import Testing

@testable import DuesData

@Suite struct MigrationTests {
    @Test func opensAStoreSavedByTheFirstVersion() throws {
        let directory = temporaryDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID()
        try saveFirstVersion(id, in: directory)

        let store = try DuesStore(directory: directory)
        let subscription = try #require(try store.library().subscriptions.first)
        #expect(subscription.id == id)
        #expect(subscription.name == "Netflix")
        #expect(subscription.prices.changes.map(\.price) == [won(17_000)])
        #expect(subscription.people == 1)
        #expect(subscription.icon.image == nil)
    }

    private func saveFirstVersion(_ id: UUID, in directory: URL) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self),
            configurations: ModelConfiguration(
                url: directory.appending(path: "Dues.store"), cloudKitDatabase: .none))
        let context = ModelContext(container)
        let record = SchemaV1.SubscriptionRecord(id: id, createdAt: .now)
        context.insert(record)
        record.name = "Netflix"
        record.initialAmount = 13_500
        record.currency = "KRW"
        record.cycle = "1month"
        record.startDay = "2026-01-09"
        record.status = "active"
        let change = SchemaV1.PriceChangeRecord(subscriptionID: id, effectiveDay: "2026-07-01")
        context.insert(change)
        change.amount = 17_000
        change.currency = "KRW"
        try context.save()
    }
}
