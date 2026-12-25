import Foundation
import SwiftData

/// 목록, 카테고리, 결제 수단처럼 이름과 순서만 있는 기록을 한 방식으로 읽고 쓴다.
protocol GroupingRecord: PersistentModel {
    associatedtype Value: Identifiable, Sendable where Value.ID == UUID
    var id: UUID { get }
    var isRemoved: Bool { get set }
    var updatedAt: Date { get set }
    var value: Value { get }
    init(id: UUID)
    func apply(_ value: Value)
    /// 저장하지 않아도 있는 값. 고치거나 지운 것만 기록으로 남긴다.
    static var builtIn: [Value] { get }
    static func order(of value: Value) -> Int
    static func name(of value: Value) -> String
}

extension ListRecord: GroupingRecord {
    var value: SubscriptionList { SubscriptionList(id: id, name: name, order: order) }

    func apply(_ value: SubscriptionList) {
        name = value.name
        order = value.order
    }

    static var builtIn: [SubscriptionList] { Defaults.lists }
    static func order(of value: SubscriptionList) -> Int { value.order }
    static func name(of value: SubscriptionList) -> String { value.name }
}

extension CategoryRecord: GroupingRecord {
    var value: DuesCore.Category {
        DuesCore.Category(id: id, name: name, colorHex: colorHex, order: order)
    }

    func apply(_ value: DuesCore.Category) {
        name = value.name
        colorHex = value.colorHex
        order = value.order
    }

    static var builtIn: [DuesCore.Category] { Defaults.categories }
    static func order(of value: DuesCore.Category) -> Int { value.order }
    static func name(of value: DuesCore.Category) -> String { value.name }
}

extension PaymentMethodRecord: GroupingRecord {
    var value: PaymentMethod {
        PaymentMethod(
            id: id, name: name, last4: last4, colorHex: colorHex,
            pattern: pattern.flatMap(PaymentMethod.Pattern.init), order: order)
    }

    func apply(_ value: PaymentMethod) {
        name = value.name
        last4 = value.last4
        colorHex = value.colorHex
        pattern = value.pattern.rawValue
        order = value.order
    }

    static var builtIn: [PaymentMethod] { [] }
    static func order(of value: PaymentMethod) -> Int { value.order }
    static func name(of value: PaymentMethod) -> String { value.name }
}

// 기본값을 저장소에 넣어 두면 새 Mac이 동기화 전에 같은 기본값을 또 만들어 중복이 생긴다. 고정된 id로
// 코드에 두고, 사용자가 바꾼 것만 기록한다.
public enum Defaults {
    public static let lists = ["개인", "업무"].enumerated().map { index, name in
        SubscriptionList(id: fixedID(kind: 1, index), name: name, order: index)
    }

    public static let categories = [
        ("엔터테인먼트", "FF453A"), ("음악", "30A46C"), ("AI", "D9785A"), ("생산성", "BF5AF2"),
        ("유틸리티", "0A84FF"), ("학습", "F5A524"), ("기타", "8E8E93"),
    ].enumerated().map { index, item in
        DuesCore.Category(
            id: fixedID(kind: 2, index), name: item.0, colorHex: item.1, order: index)
    }

    private static func fixedID(kind: UInt8, _ index: Int) -> UUID {
        UUID(
            uuid: (
                0xD0, 0xE5, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, 0, 0, kind,
                UInt8(clamping: index + 1)
            ))
    }
}
