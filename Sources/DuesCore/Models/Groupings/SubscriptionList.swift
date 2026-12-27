import Foundation

public struct SubscriptionList: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var order: Int

    public init(id: UUID, name: String, order: Int) {
        self.id = id
        self.name = name
        self.order = order
    }
}
