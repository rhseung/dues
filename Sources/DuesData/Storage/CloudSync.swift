import CoreData
import Foundation
import SwiftData

public struct SyncEvent: Hashable, Sendable {
    public let finishedAt: Date
    public let failure: String?
}

public enum CloudSync {
    /// iCloud로 보내거나 받는 일이 끝날 때마다 온다.
    public static var events: AsyncStream<SyncEvent> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                let notifications = NotificationCenter.default.notifications(
                    named: NSPersistentCloudKitContainer.eventChangedNotification)
                for await event in notifications.compactMap(event) { continuation.yield(event) }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    @Sendable private static func event(_ notification: Notification) -> SyncEvent? {
        let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
        guard let event = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event,
            let end = event.endDate
        else { return nil }
        return SyncEvent(
            finishedAt: end, failure: event.succeeded ? nil : event.error?.localizedDescription)
    }
}

#if DEBUG
    extension CloudSync {
        /// 모든 필드를 iCloud 개발 저장소에 만든다. 운영 저장소에 배포하기 전에 실행한다.
        ///
        /// 동기화만으로는 값이 들어간 적 있는 필드만 생긴다. 빠진 필드는 운영 저장소에서 저절로 생기지 않아 동기화가 멈춘다.
        public static func initializeDevelopmentSchema(container name: String) throws {
            let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            let models = MigrationPlan.schemas.last?.models ?? []
            guard let model = NSManagedObjectModel.makeManagedObjectModel(for: models) else {
                throw CocoaError(.coreData)
            }
            let description = NSPersistentStoreDescription(
                url: directory.appending(path: "Schema.store"))
            description.cloudKitContainerOptions = .init(containerIdentifier: name)
            let container = NSPersistentCloudKitContainer(name: "Dues", managedObjectModel: model)
            container.persistentStoreDescriptions = [description]
            var failure: (any Error)?
            container.loadPersistentStores { failure = $1 }
            if let failure { throw failure }
            try container.initializeCloudKitSchema()
            for store in container.persistentStoreCoordinator.persistentStores {
                try container.persistentStoreCoordinator.remove(store)
            }
        }
    }
#endif
