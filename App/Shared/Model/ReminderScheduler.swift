import DuesCore
import Foundation
import UserNotifications

final class ReminderScheduler {
    /// 결제가 아닌 알림에도 붙는다. 바꾸면 이전 버전이 예약한 알림을 찾아 지우지 못한다.
    private static let prefix = "charge/"
    /// 해지 예정 알림에만 구독 id를 담는다. `ReminderResponder`가 읽는다.
    nonisolated static let cancelKey = "cancelSubscription"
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
        content.title = String(localized: .notificationTestTitle)
        content.body = String(localized: .notificationTestBody)
        content.sound = .default
        try await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "test", content: content, trigger: nil))
    }

    private static func request(
        for reminder: PlannedReminder, format: MoneyFormat
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        let when = String(localized: .days(until: reminder.time.daysBefore))
        switch reminder.kind {
        case .charge(let price):
            content.title = String(localized: .notificationChargeTitle(reminder.name))
            content.body = String(
                localized: .notificationChargeBody(when, format.string(price)))
        case .trialEnd(let price):
            content.title = String(localized: .notificationTrialEndTitle(reminder.name))
            content.body = String(
                localized: .notificationTrialEndBody(when, format.string(price)))
        case .plannedCancel(let page):
            content.title = String(localized: .notificationPlannedCancelTitle(reminder.name))
            content.body = String(
                localized: page == nil
                    ? .notificationPlannedCancelBody(when)
                    : .notificationPlannedCancelBodyWithPage(when))
            content.userInfo = [cancelKey: reminder.subscriptionID.uuidString]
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
