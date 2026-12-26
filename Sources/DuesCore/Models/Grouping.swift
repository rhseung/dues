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
    /// 카드에 그리는 무늬. 저장하는 값이라 이름을 바꾸지 않는다.
    public enum Pattern: String, CaseIterable, Sendable {
        case waves, arcs, stripes, moon
    }

    public static let colors = [
        "22335C", "1D6B4E", "A8432C", "5A49B8", "1A66B8", "1F1F22", "E6D6B4", "D5D9DF",
    ]

    public let id: UUID
    public var name: String
    public var last4: String?
    public var colorHex: String
    public var pattern: Pattern
    public var order: Int

    /// 색이나 무늬를 고르지 않으면 순서에 따라 정한다. 새 카드가 앞 카드와 같은 색으로 보이지 않는다.
    public init(
        id: UUID, name: String, last4: String?, colorHex: String? = nil, pattern: Pattern? = nil,
        order: Int
    ) {
        self.id = id
        self.name = name
        self.last4 = last4
        self.colorHex = colorHex ?? Self.pick(from: Self.colors, order: order)
        self.pattern = pattern ?? Self.pick(from: Pattern.allCases, order: order)
        self.order = order
    }

    /// 입력 칸에 적은 끝 네 자리. 카드 번호를 통째로 넣어도 숫자 네 개만 남긴다.
    public var typedLast4: String {
        get { last4 ?? "" }
        set {
            let digits = newValue.filter { ("0"..."9").contains($0) }.suffix(4)
            last4 = digits.isEmpty ? nil : String(digits)
        }
    }

    private static func pick<Value>(from values: [Value], order: Int) -> Value {
        // 첫 카드의 순서는 1이다.
        values[max(order - 1, 0) % values.count]
    }
}
