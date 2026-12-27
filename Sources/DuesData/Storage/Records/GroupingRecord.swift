import DuesCore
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
