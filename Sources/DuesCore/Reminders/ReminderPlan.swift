import Foundation

public struct ReminderTime: Hashable, Sendable, Codable {
    public var daysBefore: Int
    public var hour: Int
    public var minute: Int

    public init(daysBefore: Int, hour: Int, minute: Int) {
        self.daysBefore = daysBefore
        self.hour = hour
        self.minute = minute
    }
}

public struct ReminderSettings: Hashable, Sendable, Codable {
    public var isEnabled = true
    public var first: ReminderTime? = ReminderTime(daysBefore: 1, hour: 9, minute: 0)
    public var second: ReminderTime?
    public var remindsTrialEnd = true

    public init() {}
}

public struct PlannedReminder: Hashable, Sendable, Identifiable {
    public enum Kind: String, Hashable, Sendable { case charge, trialEnd }

    public let kind: Kind
    public let charge: Charge
    public let name: String
    public let day: CalendarDay
    public let time: ReminderTime

    public var id: String {
        "\(charge.subscriptionID.uuidString)/\(charge.day.iso)/\(time.daysBefore)"
    }
}

public enum ReminderPlan {
    /// 결제가 이보다 멀면 아직 예약하지 않는다. 그 사이에 구독이 바뀌면 낡은 알림이 남기 때문이다.
    public static let horizon = 60
    /// 시스템이 앱마다 받아 주는 예약 수.
    public static let limit = 64

    public static func reminders(
        for subscriptions: [Subscription], settings: ReminderSettings, now: Date,
        in timeZone: TimeZone
    ) -> [PlannedReminder] {
        guard settings.isEnabled else { return [] }
        let today = CalendarDay(now, in: timeZone)
        let planned = subscriptions.flatMap { subscription in
            subscription.charges(in: today...today.adding(days: horizon)).flatMap { charge in
                reminders(for: charge, of: subscription, settings: settings)
            }
        }
        let upcoming = planned.map { ($0, $0.fireDate(in: timeZone)) }.filter { $0.1 > now }
        return upcoming.sorted { ($0.1, $0.0.id) < ($1.1, $1.0.id) }.prefix(limit).map(\.0)
    }

    private static func reminders(
        for charge: Charge, of subscription: Subscription, settings: ReminderSettings
    ) -> [PlannedReminder] {
        guard subscription.reminder != .off else { return [] }
        let fallback = ReminderTime(daysBefore: 1, hour: 9, minute: 0)
        var times = [settings.first, settings.second].compactMap(\.self)
        if case .daysBefore(let days) = subscription.reminder {
            var time = settings.first ?? fallback
            time.daysBefore = days
            times = [time]
        }
        let endsTrial = charge.day == subscription.trialEndDay && settings.remindsTrialEnd
        if endsTrial, times.isEmpty { times = [fallback] }
        // 두 알림이 같은 날이면 id가 겹쳐 하나만 남는다. 먼저 정한 시각을 쓴다.
        var seen: Set<Int> = []
        return times.filter { seen.insert($0.daysBefore).inserted }.map { time in
            PlannedReminder(
                kind: endsTrial ? .trialEnd : .charge, charge: charge, name: subscription.name,
                day: charge.day.adding(days: -time.daysBefore), time: time)
        }
    }
}

extension PlannedReminder {
    public func fireDate(in timeZone: TimeZone) -> Date {
        day.date(hour: time.hour, minute: time.minute, in: timeZone)
    }
}
