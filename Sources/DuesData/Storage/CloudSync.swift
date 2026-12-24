import CoreData
import Foundation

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
