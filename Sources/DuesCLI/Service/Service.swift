import DuesCLIText
import DuesCore
import DuesData
import Foundation

/// CLI 명령과 MCP 도구가 함께 쓰는 동작.
struct Service: Sendable {
    let store: DuesStore
    let now: @Sendable () -> Date
    let timeZone: TimeZone

    /// `DUES_NOW`는 테스트에서 오늘을 고정한다.
    static func open() throws -> Service {
        let fixed = ProcessInfo.processInfo.environment["DUES_NOW"]
            .flatMap { try? Date($0, strategy: .iso8601) }
        return Service(store: try DuesStore(), now: { fixed ?? .now }, timeZone: .current)
    }

    var today: CalendarDay { CalendarDay(now(), in: timeZone) }

    func list(status: String?) throws -> ListOutput {
        let library = try store.library()
        let today = today
        let wanted = try status.map(Parse.phase)
        return ListOutput(
            subscriptions: library.subscriptions
                .filter { wanted == nil || $0.phase(on: today) == wanted }
                .map { SubscriptionOutput($0, in: library, today: today) })
    }

    func show(_ id: String) async throws -> DetailOutput {
        let library = try store.library()
        let today = today
        let subscription = try find(id, in: library)
        let calculator = await calculator(for: library)
        let first = PriceOutput(subscription.startDay, subscription.prices.initial)
        return DetailOutput(
            subscription: SubscriptionOutput(subscription, in: library, today: today),
            priceHistory: [first]
                + subscription.prices.changes.map { PriceOutput($0.effectiveDay, $0.price) },
            monthlyEquivalent: AmountOutput(subscription.monthlyEquivalent(on: today)),
            totalSpent: TotalOutput(calculator.spent(on: subscription, through: today)))
    }

    func upcoming(days: Int?) async throws -> UpcomingOutput {
        let days = days ?? 30
        guard (0...3660).contains(days) else {
            throw ServiceError.invalid(.copy("error.days", String(days)))
        }
        let library = try store.library()
        let calculator = await calculator(for: library)
        let range = today...today.adding(days: days)
        let charges = calculator.charges(in: range)
        return UpcomingOutput(
            from: range.lowerBound.iso, through: range.upperBound.iso,
            charges: charges.map { output($0, in: library) },
            total: TotalOutput(calculator.total(of: charges)))
    }

    func summary(month: String?) async throws -> SummaryOutput {
        let month = try month.map(Parse.month) ?? today.yearMonth
        let library = try store.library()
        let calculator = await calculator(for: library)
        let charges = calculator.charges(in: month.days)
        return SummaryOutput(
            month: month.iso, total: TotalOutput(calculator.total(of: charges)),
            charges: charges.map { output($0, in: library) },
            monthlyEquivalent: TotalOutput(calculator.monthlyEquivalent(on: today)))
    }

    func add(
        _ fields: SubscriptionFields, allowDuplicate: Bool, dryRun: Bool
    ) throws -> ChangeOutput {
        let library = try store.library()
        let added = try store.add(
            try fields.makeDraft(in: library), allowDuplicate: allowDuplicate, dryRun: dryRun,
            now: now())
        return change(added, in: library, dryRun: dryRun)
    }

    func update(_ id: String, _ fields: SubscriptionFields, dryRun: Bool) throws -> ChangeOutput {
        guard !fields.isEmpty else {
            throw ServiceError.invalid(.copy("error.nothing-to-change"))
        }
        let library = try store.library()
        let subscription = try find(id, in: library)
        var draft = SubscriptionDraft(subscription, on: today)
        try fields.apply(to: &draft, in: library)
        let updated = try store.update(
            subscription.id, with: draft, today: today, dryRun: dryRun, now: now())
        return change(updated, in: library, dryRun: dryRun)
    }

    func setStatus(
        _ id: String, _ status: String, on day: String?, dryRun: Bool
    ) throws -> ChangeOutput {
        let library = try store.library()
        let subscription = try find(id, in: library)
        let day = try day.map { try Parse.day($0, "on") } ?? today
        let updated = try store.setStatus(
            subscription.id, to: try Parse.status(status, on: day), dryRun: dryRun, now: now())
        return change(updated, in: library, dryRun: dryRun)
    }

    func delete(_ id: String, confirmed: Bool, dryRun: Bool) throws -> ChangeOutput {
        guard confirmed || dryRun else {
            throw ServiceError.invalid(
                .copy("error.delete-unconfirmed"),
                hint: .copy("error.delete-unconfirmed-hint"))
        }
        let library = try store.library()
        let deleted = try store.delete(try find(id, in: library).id, dryRun: dryRun)
        return change(deleted, in: library, dryRun: dryRun)
    }

    private func change(
        _ subscription: Subscription, in library: Library, dryRun: Bool
    ) -> ChangeOutput {
        ChangeOutput(
            saved: !dryRun,
            subscription: SubscriptionOutput(subscription, in: library, today: today))
    }

    private func output(_ charge: Charge, in library: Library) -> ChargeOutput {
        ChargeOutput(
            subscriptionId: charge.subscriptionID.uuidString,
            name: library.subscription(charge.subscriptionID)?.name ?? "", date: charge.day.iso,
            amount: charge.price.plainText, currency: charge.price.currency.rawValue)
    }

    private func find(_ id: String, in library: Library) throws -> Subscription {
        let prefix = id.uppercased()
        guard prefix.count >= 4 else { throw ServiceError.notFound(id) }
        let matches = library.subscriptions.filter { $0.id.uuidString.hasPrefix(prefix) }
        guard matches.count < 2 else {
            throw ServiceError.invalid(
                .copy("error.ambiguous-id", id), hint: .copy("error.ambiguous-id-hint"))
        }
        guard let match = matches.first else { throw ServiceError.notFound(id) }
        return match
    }

    private func calculator(for library: Library) async -> SpendingCalculator {
        let base = library.preferences.baseCurrency
        let needsRates = library.subscriptions.contains { subscription in
            ([subscription.prices.initial] + subscription.prices.changes.map(\.price))
                .contains { $0.currency != base }
        }
        var snapshot = store.cachedRates()
        if needsRates {
            do {
                snapshot = try await store.refreshRates(now: now())
            } catch {
                Console.info(.shown("rates.stale"))
            }
        }
        return SpendingCalculator(
            subscriptions: library.subscriptions,
            rates: snapshot?.exchangeRates ?? ExchangeRates(base: base, rates: [:]),
            currency: base)
    }
}

extension PriceOutput {
    fileprivate init(_ day: CalendarDay, _ price: Money) {
        self.init(from: day.iso, amount: price.plainText, currency: price.currency.rawValue)
    }
}
