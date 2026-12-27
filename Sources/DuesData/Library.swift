import DuesCore
import Foundation

/// 한 시점의 저장소 내용 전부.
public struct Library: Hashable, Sendable {
    public var subscriptions: [Subscription] = []
    public var lists: [SubscriptionList] = []
    public var categories: [DuesCore.Category] = []
    public var paymentMethods: [PaymentMethod] = []
    public var preferences = Preferences()

    public init() {}

    public func subscription(_ id: UUID) -> Subscription? { subscriptions.first { $0.id == id } }
    public func list(_ id: UUID?) -> SubscriptionList? { lists.first { $0.id == id } }
    public func category(_ id: UUID?) -> DuesCore.Category? { categories.first { $0.id == id } }

    public func paymentMethod(_ id: UUID?) -> PaymentMethod? {
        paymentMethods.first { $0.id == id }
    }
}
