import DuesData
import UserNotifications

/// 앱을 보고 있을 때도 알림을 띄우고, 해지 예정 알림을 누르면 해지 페이지를 연다.
final class ReminderResponder: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderResponder()

    /// 앱이 꺼져 있을 때 누른 알림도 받으려면 앱이 다 뜨기 전에 불러야 한다.
    func start() { UNUserNotificationCenter.current().delegate = self }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    // async로 받으면 끝났다는 신호를 메인 스레드 밖에서 보내 iOS가 앱을 멈춘다.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let value = response.notification.request.content.userInfo[ReminderScheduler.cancelKey]
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
            let id = (value as? String).flatMap(UUID.init(uuidString:))
        {
            Task { @MainActor in Launch.shared.model?.openCancelPage(of: id) }
        }
        completionHandler()
    }
}
