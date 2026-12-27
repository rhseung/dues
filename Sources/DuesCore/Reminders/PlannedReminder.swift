import Foundation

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

extension PlannedReminder {
    public func fireDate(in timeZone: TimeZone) -> Date {
        day.date(hour: time.hour, minute: time.minute, in: timeZone)
    }
}
