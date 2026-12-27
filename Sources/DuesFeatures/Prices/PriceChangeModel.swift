import DuesCore
import DuesData
import Foundation
import Observation

/// 가격 변경을 추가하는 양식의 상태.
@MainActor @Observable
public final class PriceChangeModel {
    public var amountText = ""
    public var day: CalendarDay

    private let id: UUID
    private let workspace: Workspace

    /// 새 금액은 지금 내는 통화로 적는다.
    public let currency: CurrencyCode
    public let earliestDay: CalendarDay

    public init(_ subscription: Subscription, in workspace: Workspace) {
        self.workspace = workspace
        id = subscription.id
        day = workspace.today
        currency = subscription.prices.price(on: workspace.today).currency
        earliestDay = subscription.startDay
    }

    public var canAdd: Bool { price != nil }

    /// 저장했으면 `true`.
    public func add() -> Bool {
        guard let price else { return false }
        return workspace.perform { try $0.setPrice(id, price, from: day) } != nil
    }

    private var price: Money? {
        Money(typed: amountText, currency).flatMap { $0.minorUnits < 0 ? nil : $0 }
    }
}
