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
    public var status: Status
    public var listID: UUID?
    public var categoryID: UUID?
    public var paymentMethodID: UUID?
    public var icon: ServiceIcon
    public var reminder: Reminder
    public var notes: String
    public var cancelURL: URL?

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
        notes: String = "", cancelURL: URL? = nil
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
    }

    public enum Phase: String, CaseIterable, Sendable, Codable {
        case trial, active, ended, canceled, archived
    }

    public func phase(on today: CalendarDay) -> Phase {
        switch status {
        case .canceled: return .canceled
        case .archived: return .archived
        case .active: break
        }
        if let trialEndDay, today < trialEndDay { return .trial }
        return nextCharge(from: today) == nil ? .ended : .active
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

    public init(symbol: String?, colorHex: String?) {
        self.symbol = symbol
        self.colorHex = colorHex
    }
}
