import Foundation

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
