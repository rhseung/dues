import Foundation
import SwiftData

extension DuesStore {
    @discardableResult
    public func add(
        _ draft: SubscriptionDraft, id: UUID = UUID(), allowDuplicate: Bool = false,
        dryRun: Bool = false, now: Date = .now
    ) throws -> Subscription {
        try Self.validate(draft)
        return try write { context in
            let subscription = draft.makeSubscription(id: id)
            if !allowDuplicate {
                let twin = try Self.subscriptions(in: context).first {
                    $0.name == subscription.name && $0.startDay == subscription.startDay
                }
                if let twin {
                    throw StoreError.duplicate(
                        name: twin.name, startDay: twin.startDay, existing: twin.id)
                }
            }
            if !dryRun { try Self.save(subscription, in: context, now: now) }
            return subscription
        }
    }

    /// 금액이 바뀌면 `today`부터의 가격 기록으로 남긴다.
    @discardableResult
    public func update(
        _ id: UUID, with draft: SubscriptionDraft, today: CalendarDay, dryRun: Bool = false,
        now: Date = .now
    ) throws -> Subscription {
        try Self.validate(draft)
        return try change(id, dryRun: dryRun, now: now) { $0 = draft.updating($0, on: today) }
    }

    @discardableResult
    public func setStatus(
        _ id: UUID, to status: Subscription.Status, dryRun: Bool = false, now: Date = .now
    ) throws -> Subscription {
        try change(id, dryRun: dryRun, now: now) { $0.status = status }
    }

    @discardableResult
    public func setPrice(
        _ id: UUID, _ price: Money, from day: CalendarDay, now: Date = .now
    ) throws -> Subscription {
        guard price.minorUnits >= 0 else { throw StoreError.invalid([.negativePrice]) }
        return try change(id, now: now) {
            $0.prices = $0.prices.setting(price, from: day, firstChargeDay: $0.firstChargeDay)
        }
    }

    @discardableResult
    public func removePriceChange(
        _ id: UUID, on day: CalendarDay, now: Date = .now
    ) throws -> Subscription {
        try change(id, now: now) { $0.prices = $0.prices.removingChange(on: day) }
    }

    @discardableResult
    public func delete(_ id: UUID, dryRun: Bool = false) throws -> Subscription {
        try write { context in
            guard let found = try Self.subscriptions(in: context).first(where: { $0.id == id })
            else { throw StoreError.notFound(id) }
            if !dryRun { try Self.erase(id, in: context) }
            return found
        }
    }

    private func change(
        _ id: UUID, dryRun: Bool = false, now: Date, _ body: (inout Subscription) -> Void
    ) throws -> Subscription {
        try write { context in
            guard
                var subscription = try Self.subscriptions(in: context).first(where: {
                    $0.id == id
                })
            else { throw StoreError.notFound(id) }
            let old = subscription
            body(&subscription)
            if !dryRun, subscription != old {
                try Self.save(subscription, in: context, now: now)
            }
            return subscription
        }
    }

    private static func validate(_ draft: SubscriptionDraft) throws {
        let problems = draft.problems
        guard problems.isEmpty else { throw StoreError.invalid(problems) }
    }

    static func save(_ subscription: Subscription, in context: ModelContext, now: Date) throws {
        let id = subscription.id
        let records = try context.fetch(
            FetchDescriptor<SubscriptionRecord>(predicate: #Predicate { $0.id == id }))
        if records.isEmpty {
            let record = SubscriptionRecord(id: id, createdAt: now)
            context.insert(record)
            record.apply(subscription, now: now)
        }
        for record in records { record.apply(subscription, now: now) }
        try savePriceChanges(of: subscription, in: context, now: now)
    }

    private static func savePriceChanges(
        of subscription: Subscription, in context: ModelContext, now: Date
    ) throws {
        let id = subscription.id
        let records = try context.fetch(
            FetchDescriptor<PriceChangeRecord>(predicate: #Predicate { $0.subscriptionID == id }))
        var wanted = Dictionary(
            uniqueKeysWithValues: subscription.prices.changes.map { ($0.effectiveDay.iso, $0) })
        for record in records {
            guard let change = wanted.removeValue(forKey: record.effectiveDay) else {
                context.delete(record)
                continue
            }
            if record.change != change { record.apply(change, now: now) }
        }
        for change in wanted.values {
            let record = PriceChangeRecord(
                subscriptionID: id, effectiveDay: change.effectiveDay.iso)
            context.insert(record)
            record.apply(change, now: now)
        }
    }

    // 배치 삭제(`delete(model:where:)`)는 동기화 기록을 남기지 않을 수 있어 하나씩 지운다.
    static func erase(_ id: UUID, in context: ModelContext) throws {
        try context.fetch(
            FetchDescriptor<SubscriptionRecord>(predicate: #Predicate { $0.id == id })
        ).forEach(context.delete)
        try context.fetch(
            FetchDescriptor<PriceChangeRecord>(predicate: #Predicate { $0.subscriptionID == id })
        ).forEach(context.delete)
    }
}

extension PriceChangeRecord {
    fileprivate func apply(_ change: PriceChange, now: Date) {
        amount = change.price.minorUnits
        currency = change.price.currency.rawValue
        updatedAt = now
    }
}
