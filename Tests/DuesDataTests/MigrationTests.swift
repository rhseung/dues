import DuesCore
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

    @Test func givesColorsToPaymentMethodsSavedByTheSecondVersion() throws {
        let directory = temporaryDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try saveSecondVersion(["첫 카드", "둘째 카드"], in: directory)

        let store = try DuesStore(directory: directory)
        var methods = try store.library().paymentMethods
        #expect(methods.map(\.name) == ["첫 카드", "둘째 카드"])
        #expect(methods.map(\.last4) == ["1234", "1234"])
        #expect(methods.map(\.colorHex) == Array(PaymentMethod.colors.prefix(2)))
        #expect(methods.map(\.pattern) == [.waves, .arcs])

        methods[0].colorHex = PaymentMethod.colors[6]
        methods[0].pattern = .moon
        try store.save(methods[0])
        #expect(try store.library().paymentMethods == methods)
    }

    @Test func keepsSubscriptionsSavedByTheThirdVersion() throws {
        let directory = temporaryDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID()
        try saveThirdVersion(id, in: directory)

        let store = try DuesStore(directory: directory)
        var subscription = try #require(try store.library().subscriptions.first)
        #expect(subscription.id == id)
        #expect(subscription.people == 4)
        #expect(subscription.icon.image == Data([1, 2, 3]))
        #expect(subscription.plannedCancelDay == nil)

        let today = try day("2026-12-26")
        var edit = SubscriptionDraft(subscription, on: today)
        edit.plannedCancelDay = try day("2027-01-08")
        subscription = try store.update(id, with: edit, today: today)
        #expect(try DuesStore(directory: directory).library().subscriptions == [subscription])
    }

    private func saveThirdVersion(_ id: UUID, in directory: URL) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV3.self),
            configurations: ModelConfiguration(
                url: directory.appending(path: "Dues.store"), cloudKitDatabase: .none))
        let context = ModelContext(container)
        let record = SchemaV2.SubscriptionRecord(id: id, createdAt: .now)
        context.insert(record)
        record.name = "Netflix"
        record.initialAmount = 17_000
        record.currency = "KRW"
        record.cycle = "1month"
        record.startDay = "2026-01-09"
        record.status = "active"
        record.people = 4
        record.iconImage = Data([1, 2, 3])
        try context.save()
    }

    private func saveSecondVersion(_ names: [String], in directory: URL) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            configurations: ModelConfiguration(
                url: directory.appending(path: "Dues.store"), cloudKitDatabase: .none))
        let context = ModelContext(container)
        for (offset, name) in names.enumerated() {
            let record = SchemaV1.PaymentMethodRecord(id: UUID())
            context.insert(record)
            record.name = name
            record.last4 = "1234"
            record.order = offset + 1
        }
        try context.save()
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
