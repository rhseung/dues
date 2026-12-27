import DuesCore
import Foundation
import SwiftData

extension DuesStore {
    /// 한 번에 저장한다. 하나라도 저장할 수 없으면 아무것도 바꾸지 않는다.
    @discardableResult
    public func add(_ candidates: [ImportCandidate], now: Date = .now) throws -> [Subscription] {
        if let bad = candidates.first(where: { !$0.draft.problems.isEmpty }) {
            throw StoreError.invalid(bad.draft.problems)
        }
        return try write { context in
            let writer = TransferWriter(context: context, now: now)
            var lists = try Self.values(ListRecord.self, in: context)
            var categories = try Self.values(CategoryRecord.self, in: context)
            var methods = try Self.values(PaymentMethodRecord.self, in: context)
            let subscriptions = try candidates.map { candidate in
                var draft = candidate.draft
                draft.listID =
                    try candidate.listName.map { name in
                        try writer.group(name, as: ListRecord.self, in: &lists) {
                            SubscriptionList(id: UUID(), name: name, order: $0)
                        }
                    } ?? draft.listID ?? lists.first?.id
                draft.categoryID =
                    try candidate.categoryName.map { name in
                        try writer.group(name, as: CategoryRecord.self, in: &categories) {
                            DuesCore.Category(
                                id: UUID(), name: name,
                                colorHex: DuesCore.Category.defaultColorHex, order: $0)
                        }
                    } ?? draft.categoryID
                draft.paymentMethodID =
                    try candidate.paymentMethodName.map { name in
                        try writer.group(name, as: PaymentMethodRecord.self, in: &methods) {
                            PaymentMethod(id: UUID(), name: name, last4: nil, order: $0)
                        }
                    } ?? draft.paymentMethodID
                var subscription = draft.makeSubscription(id: UUID())
                subscription.status = candidate.status
                return subscription
            }
            try writer.save(subscriptions)
            return subscriptions
        }
    }

    /// 백업에 있는 항목을 id로 맞춰 되돌린다. 백업에 없는 항목은 지우지 않는다.
    public func restore(_ library: Library, now: Date = .now) throws {
        try write { context in
            let writer = TransferWriter(context: context, now: now)
            for value in library.lists { try writer.put(value, as: ListRecord.self) }
            for value in library.categories { try writer.put(value, as: CategoryRecord.self) }
            for value in library.paymentMethods {
                try writer.put(value, as: PaymentMethodRecord.self)
            }
            try writer.save(library.subscriptions)
        }
        try save(library.preferences, now: now)
    }
}

private struct TransferWriter {
    let context: ModelContext
    let now: Date

    // 같은 시각으로 저장하면 원본의 순서를 잃는다.
    func save(_ subscriptions: [Subscription]) throws {
        for (offset, subscription) in subscriptions.enumerated() {
            try DuesStore.save(
                subscription, in: context, now: now.addingTimeInterval(TimeInterval(offset) / 1000))
        }
    }

    func put<Record: GroupingRecord>(_ value: Record.Value, as type: Record.Type) throws {
        try DuesStore.edit(value.id, as: type, in: context, now: now) {
            $0.apply(value)
            $0.isRemoved = false
        }
    }

    func group<Record: GroupingRecord>(
        _ name: String, as type: Record.Type, in known: inout [Record.Value],
        make: (Int) -> Record.Value
    ) throws -> UUID {
        if let match = known.first(where: {
            Record.name(of: $0).caseInsensitiveCompare(name) == .orderedSame
        }) {
            return match.id
        }
        let value = make((known.last.map(Record.order) ?? 0) + 1)
        try put(value, as: type)
        known.append(value)
        return value.id
    }
}
