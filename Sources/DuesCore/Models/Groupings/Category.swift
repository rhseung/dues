import Foundation

public struct Category: Identifiable, Hashable, Sendable {
    /// 색을 정하지 않았거나 카테고리가 없는 구독을 나타내는 회색.
    public static let defaultColorHex = "8E8E93"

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
