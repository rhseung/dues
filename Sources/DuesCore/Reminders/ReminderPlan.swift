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
    /// 결제와 체험 종료 알림을 켰는지. 해지 예정 알림은 `plannedCancel`이 비었는지로 정한다.
    public var isEnabled = true
    public var first: ReminderTime? = ReminderTime(daysBefore: 1, hour: 9, minute: 0)
    public var second: ReminderTime?
    public var remindsTrialEnd = true
    /// 해지 예정일 전에 알릴 때마다 하나씩.
    public var plannedCancel = [3, 1].map { ReminderTime(daysBefore: $0, hour: 9, minute: 0) }

    public init() {}

    /// 예전 버전이 저장한 설정에는 나중에 생긴 값이 없다.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try values.decode(Bool.self, forKey: .isEnabled)
        first = try values.decodeIfPresent(ReminderTime.self, forKey: .first)
        second = try values.decodeIfPresent(ReminderTime.self, forKey: .second)
        remindsTrialEnd = try values.decode(Bool.self, forKey: .remindsTrialEnd)
        plannedCancel =
            try values.decodeIfPresent([ReminderTime].self, forKey: .plannedCancel)
            ?? plannedCancel
    }

    public static let allowedPlannedCancelCounts = 0...5

    /// 해지 예정일 전에 몇 번 알리는지. 늘리면 아직 쓰지 않은 날을 더하고, 줄이면 뒤에서부터 뺀다.
    public var plannedCancelCount: Int {
        get { plannedCancel.count }
        set {
            let count = min(max(newValue, 0), Self.allowedPlannedCancelCounts.upperBound)
            plannedCancel = Array(plannedCancel.prefix(count))
            let unused = [3, 1, 0, 7, 14, 2, 5].filter { days in
                !plannedCancel.contains { $0.daysBefore == days }
            }
            let last = plannedCancel.last
            for days in unused.prefix(count - plannedCancel.count) {
                plannedCancel.append(
                    ReminderTime(
                        daysBefore: days, hour: last?.hour ?? 9, minute: last?.minute ?? 0))
            }
        }
    }
}

public struct PlannedReminder: Hashable, Sendable, Identifiable {
    public enum Kind: Hashable, Sendable {
        case charge(Money)
        case trialEnd(Money)
        /// 해지 페이지가 있으면 함께 담는다.
        case plannedCancel(URL?)
    }

    public let kind: Kind
    public let subscriptionID: UUID
    public let name: String
    /// 결제하거나 해지할 날.
    public let eventDay: CalendarDay
    public let time: ReminderTime

    /// 알리는 날.
    public var day: CalendarDay { eventDay.adding(days: -time.daysBefore) }

    public var id: String {
        let event = "\(subscriptionID.uuidString)/\(eventDay.iso)/\(time.daysBefore)"
        if case .plannedCancel = kind { return "\(event)/cancel/\(time.hour):\(time.minute)" }
        return event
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
        // 해지 알림은 한 번 놓치면 다시 오지 않는다. 앱을 오래 열지 않아도 오도록 먼 날도 예약하고,
        // 예약 수가 모자라면 결제 알림보다 먼저 넣는다.
        let cancels = upcoming(
            subscriptions.flatMap { plannedCancels(of: $0, settings: settings) }, now, timeZone)
        let charges = upcoming(
            charges(of: subscriptions, settings: settings, today: CalendarDay(now, in: timeZone)),
            now, timeZone)
        return upcoming(Array((cancels + charges).prefix(limit)), now, timeZone)
    }

    /// 아직 지나지 않은 알림을 이른 것부터.
    private static func upcoming(
        _ reminders: [PlannedReminder], _ now: Date, _ timeZone: TimeZone
    ) -> [PlannedReminder] {
        reminders.map { ($0, $0.fireDate(in: timeZone)) }.filter { $0.1 > now }
            .sorted { ($0.1, $0.0.id) < ($1.1, $1.0.id) }.map(\.0)
    }

    private static func plannedCancels(
        of subscription: Subscription, settings: ReminderSettings
    ) -> [PlannedReminder] {
        guard subscription.status == .active, let day = subscription.plannedCancelDay else {
            return []
        }
        return Set(settings.plannedCancel).map { time in
            PlannedReminder(
                kind: .plannedCancel(subscription.cancelURL), subscriptionID: subscription.id,
                name: subscription.name, eventDay: day, time: time)
        }
    }

    private static func charges(
        of subscriptions: [Subscription], settings: ReminderSettings, today: CalendarDay
    ) -> [PlannedReminder] {
        guard settings.isEnabled else { return [] }
        return subscriptions.flatMap { subscription in
            subscription.charges(in: today...today.adding(days: horizon)).flatMap { charge in
                reminders(for: charge, of: subscription, settings: settings)
            }
        }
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
                kind: endsTrial ? .trialEnd(charge.price) : .charge(charge.price),
                subscriptionID: subscription.id, name: subscription.name, eventDay: charge.day,
                time: time)
        }
    }
}

extension PlannedReminder {
    public func fireDate(in timeZone: TimeZone) -> Date {
        day.date(hour: time.hour, minute: time.minute, in: timeZone)
    }
}
