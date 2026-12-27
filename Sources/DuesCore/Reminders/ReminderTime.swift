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
