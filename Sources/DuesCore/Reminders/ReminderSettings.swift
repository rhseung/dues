import Foundation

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
