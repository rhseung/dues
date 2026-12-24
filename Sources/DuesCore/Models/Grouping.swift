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

public struct Category: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var colorHex: String
    public var order: Int

    public init(id: UUID, name: String, colorHex: String, order: Int) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.order = order
    }
}

public struct PaymentMethod: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var last4: String?
    public var order: Int

    public init(id: UUID, name: String, last4: String?, order: Int) {
        self.id = id
        self.name = name
        self.last4 = last4
        self.order = order
    }
}
