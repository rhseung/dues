import DuesCore
import Foundation
import SwiftData

extension DuesStore {
    public func save(_ list: SubscriptionList, now: Date = .now) throws {
        try save(list, name: list.name, as: ListRecord.self, now: now)
    }

    public func save(_ category: DuesCore.Category, now: Date = .now) throws {
        try save(category, name: category.name, as: CategoryRecord.self, now: now)
    }

    public func save(_ method: PaymentMethod, now: Date = .now) throws {
        try save(method, name: method.name, as: PaymentMethodRecord.self, now: now)
    }

    /// 지운 목록을 쓰던 구독은 목록이 없는 상태로 남는다.
    public func removeList(_ id: UUID, now: Date = .now) throws {
        try remove(id, as: ListRecord.self, now: now)
    }

    public func removeCategory(_ id: UUID, now: Date = .now) throws {
        try remove(id, as: CategoryRecord.self, now: now)
    }

    public func removePaymentMethod(_ id: UUID, now: Date = .now) throws {
        try remove(id, as: PaymentMethodRecord.self, now: now)
    }

    public func save(_ preferences: Preferences, now: Date = .now) throws {
        try write { context in
            let records = try context.fetch(FetchDescriptor<PreferenceRecord>())
            for (key, value) in preferences.stored {
                let matching = records.filter { $0.key == key }
                if matching.isEmpty {
                    let record = PreferenceRecord(key: key)
                    context.insert(record)
                    record.value = value
                    record.updatedAt = now
                }
                for record in matching where record.value != value {
                    record.value = value
                    record.updatedAt = now
                }
            }
        }
    }

    public func eraseEverything() throws {
        try write { context in
            try context.fetch(FetchDescriptor<SubscriptionRecord>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<PriceChangeRecord>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<ListRecord>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<CategoryRecord>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<PaymentMethodRecord>()).forEach(context.delete)
            try context.fetch(FetchDescriptor<PreferenceRecord>()).forEach(context.delete)
        }
    }

    private func save<Record: GroupingRecord>(
        _ value: Record.Value, name: String, as type: Record.Type, now: Date
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw StoreError.emptyName
        }
        try write { context in
            try Self.edit(value.id, as: type, in: context, now: now) {
                $0.apply(value)
                $0.isRemoved = false
            }
        }
    }

    private func remove<Record: GroupingRecord>(
        _ id: UUID, as type: Record.Type, now: Date
    ) throws {
        try write { context in
            try Self.edit(id, as: type, in: context, now: now) { $0.isRemoved = true }
        }
    }

    static func edit<Record: GroupingRecord>(
        _ id: UUID, as type: Record.Type, in context: ModelContext, now: Date,
        _ body: (Record) -> Void
    ) throws {
        // 제네릭 모델의 #Predicate는 런타임에 키 경로를 찾지 못해 실패한다.
        var records = try context.fetch(FetchDescriptor<Record>()).filter { $0.id == id }
        if records.isEmpty {
            let record = Record(id: id)
            context.insert(record)
            records = [record]
        }
        for record in records {
            body(record)
            record.updatedAt = now
        }
    }
}
