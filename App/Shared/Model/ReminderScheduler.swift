import DuesData
import Foundation
import UserNotifications

final class ReminderScheduler {
    private static let prefix = "charge/"
    private var current: Task<Void, Never>?

    /// 예약을 모두 새로 만든다. 앞선 예약이 끝나기를 기다려 순서가 섞이지 않게 한다.
    func schedule(
        _ subscriptions: [Subscription], settings: ReminderSettings, format: MoneyFormat
    ) {
        let reminders = ReminderPlan.reminders(
            for: subscriptions, settings: settings, now: .now, in: .current)
        let previous = current
        previous?.cancel()
        current = Task {
            await previous?.value
            let center = UNUserNotificationCenter.current()
            let old = await center.pendingNotificationRequests().map(\.identifier)
                .filter { $0.hasPrefix(Self.prefix) }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard await center.notificationSettings().authorizationStatus == .authorized else {
                return
            }
            for reminder in reminders {
                guard !Task.isCancelled else { return }
                try? await center.add(Self.request(for: reminder, format: format))
            }
        }
    }

    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func sendTest() async throws {
        let content = UNMutableNotificationContent()
        content.title = "Dues 테스트 알림"
        content.body = "결제 알림은 이렇게 보여요."
        content.sound = .default
        try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "test", content: content, trigger: nil))
    }

    private static func request(
        for reminder: PlannedReminder, format: MoneyFormat
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        let price = format.string(reminder.charge.price)
        let when =
            switch reminder.time.daysBefore {
            case 0: "오늘"
            case 1: "내일"
            case let days: "\(days)일 뒤"
            }
        switch reminder.kind {
        case .charge:
            content.title = "\(reminder.name) 결제 예정"
            content.body = "\(when) \(price)이 결제돼요."
        case .trialEnd:
            content.title = "\(reminder.name) 무료 체험 종료"
            content.body = "\(when) 체험이 끝나고 \(price)이 결제돼요."
        }
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(
                year: reminder.day.year, month: reminder.day.month, day: reminder.day.day,
                hour: reminder.time.hour, minute: reminder.time.minute),
            repeats: false)
        return UNNotificationRequest(
            identifier: prefix + reminder.id, content: content, trigger: trigger)
    }
}
