import CoreData
import DuesCore
import Foundation
import SwiftData

public struct DuesStore: Sendable {
    let container: ModelContainer
    public let directory: URL

    /// `cloudContainer`는 앱만 넘긴다. CLI가 함께 동기화하면 같은 파일을 두 프로세스가 올린다.
    public init(directory: URL = Self.defaultDirectory, cloudContainer: String? = nil) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.directory = directory
        let configuration = ModelConfiguration(
            url: directory.appending(path: "Dues.store"),
            cloudKitDatabase: cloudContainer.map { .private($0) } ?? .none)
        container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV4.self), migrationPlan: MigrationPlan.self,
            configurations: configuration)
    }

    public static var defaultDirectory: URL {
        if let path = ProcessInfo.processInfo.environment["DUES_DATA_DIR"], !path.isEmpty {
            return URL(filePath: path, directoryHint: .isDirectory)
        }
        return .userLibraryDirectory.appending(
            path: "Application Support/Dues", directoryHint: .isDirectory)
    }

    /// 앱, CLI, iCloud 중 누가 바꿔도 온다.
    public var changes: AsyncStream<Void> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                let notifications = NotificationCenter.default.notifications(
                    named: .NSPersistentStoreRemoteChange)
                for await _ in notifications.map({ _ in () }) { continuation.yield() }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // 읽을 때마다 컨텍스트를 새로 만든다. 다시 쓰면 다른 프로세스가 바꾼 값 대신 예전 값을 돌려준다.
    func read<Result>(_ body: (ModelContext) throws -> Result) throws -> Result {
        try body(ModelContext(container))
    }

    func write<Result>(_ body: (ModelContext) throws -> Result) throws -> Result {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let result = try body(context)
        if context.hasChanges { try context.save() }
        return result
    }

    public func library() throws -> Library {
        try read { context in
            var library = Library()
            library.subscriptions = try Self.subscriptions(in: context)
            library.lists = try Self.values(ListRecord.self, in: context)
            library.categories = try Self.values(CategoryRecord.self, in: context)
            library.paymentMethods = try Self.values(PaymentMethodRecord.self, in: context)
            let stored = try context.fetch(
                FetchDescriptor<PreferenceRecord>(sortBy: [SortDescriptor(\.updatedAt)]))
            library.preferences = Preferences(
                stored: Dictionary(stored.map { ($0.key, $0.value) }) { _, newest in newest })
            return library
        }
    }

    static func subscriptions(in context: ModelContext) throws -> [Subscription] {
        let changes = Dictionary(
            grouping: try context.fetch(FetchDescriptor<PriceChangeRecord>()),
            by: \.subscriptionID)
        let records = try context.fetch(
            FetchDescriptor<SubscriptionRecord>(sortBy: [
                SortDescriptor(\.updatedAt, order: .reverse)
            ]))
        var seen: Set<UUID> = []
        return records.filter { seen.insert($0.id).inserted }
            .sorted {
                ($0.createdAt, $0.name, $0.id.uuidString)
                    < ($1.createdAt, $1.name, $1.id.uuidString)
            }
            .compactMap { $0.subscription(changes: changes[$0.id] ?? []) }
    }

    static func values<Record: GroupingRecord>(
        _ type: Record.Type, in context: ModelContext
    ) throws -> [Record.Value] {
        let records = try context.fetch(FetchDescriptor<Record>())
            .sorted { $0.updatedAt < $1.updatedAt }
        var values = Dictionary(uniqueKeysWithValues: Record.builtIn.map { ($0.id, $0) })
        for record in records { values[record.id] = record.isRemoved ? nil : record.value }
        return values.values.sorted {
            (Record.order(of: $0), $0.id.uuidString) < (Record.order(of: $1), $1.id.uuidString)
        }
    }
}
