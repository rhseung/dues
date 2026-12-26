import Foundation

public struct Subscription: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var prices: PriceHistory
    public var cycle: BillingCycle
    public var startDay: CalendarDay
    public var trialEndDay: CalendarDay?
    /// 이날까지 결제한다. 이날의 결제도 포함한다.
    public var endDay: CalendarDay?
    /// 해지하려고 정해 둔 날. 이날 전에 알리기만 하고 결제는 그대로 이어진다.
    public var plannedCancelDay: CalendarDay?
    public var status: Status
    public var listID: UUID?
    public var categoryID: UUID?
    public var paymentMethodID: UUID?
    public var icon: ServiceIcon
    public var reminder: Reminder
    public var notes: String
    public var cancelURL: URL?
    /// 나를 포함해 요금을 나눠 내는 사람 수. 가격은 나누기 전 금액이다.
    public var people: Int

    /// 해지와 보관은 그날까지의 결제만 남긴다.
    public enum Status: Hashable, Sendable {
        case active
        case canceled(on: CalendarDay)
        case archived(on: CalendarDay)
    }

    public init(
        id: UUID, name: String, prices: PriceHistory, cycle: BillingCycle, startDay: CalendarDay,
        trialEndDay: CalendarDay? = nil, endDay: CalendarDay? = nil, status: Status = .active,
        listID: UUID? = nil, categoryID: UUID? = nil, paymentMethodID: UUID? = nil,
        icon: ServiceIcon = .init(symbol: nil, colorHex: nil), reminder: Reminder = .standard,
        notes: String = "", cancelURL: URL? = nil, people: Int = 1,
        plannedCancelDay: CalendarDay? = nil
    ) {
        self.id = id
        self.name = name
        self.prices = prices
        self.cycle = cycle
        self.startDay = startDay
        self.trialEndDay = trialEndDay
        self.endDay = endDay
        self.status = status
        self.listID = listID
        self.categoryID = categoryID
        self.paymentMethodID = paymentMethodID
        self.icon = icon
        self.reminder = reminder
        self.notes = notes
        self.cancelURL = cancelURL
        self.people = people
        self.plannedCancelDay = plannedCancelDay
    }

    public enum Phase: String, CaseIterable, Sendable, Codable {
        case trial, active, ended, canceled, archived

        /// 아직 쓰고 있다. 남은 결제가 없어도 이미 낸 기간이 지나지 않았으면 쓰는 중이다.
        public var isRunning: Bool { self == .trial || self == .active }
    }

    public func phase(on today: CalendarDay) -> Phase {
        switch status {
        case .canceled: return .canceled
        case .archived: return .archived
        case .active: break
        }
        if let trialEndDay, today < trialEndDay { return .trial }
        return nextCharge(from: today) != nil || isPaid(on: today) ? .active : .ended
    }
}

public enum Reminder: Hashable, Sendable {
    case standard
    case off
    case daysBefore(Int)
}

public struct ServiceIcon: Hashable, Sendable {
    /// SF Symbol 이름이나 이모지, 글자 하나. 없으면 이름의 첫 글자를 쓴다.
    public var symbol: String?
    public var colorHex: String?
    /// 직접 고른 그림. 있으면 기호와 로고 대신 쓴다.
    public var image: Data?

    public init(symbol: String?, colorHex: String?, image: Data? = nil) {
        self.symbol = symbol
        self.colorHex = colorHex
        self.image = image
    }
}
