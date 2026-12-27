import DuesCore
import Foundation

/// 마지막으로 받은 환율. 다시 받을 수 있는 값이라 동기화하지 않고 저장소 옆 파일에 둔다.
public struct RateSnapshot: Hashable, Sendable, Codable {
    public let base: CurrencyCode
    public let rates: [String: Decimal]
    public let fetchedAt: Date

    public init(base: CurrencyCode, rates: [String: Decimal], fetchedAt: Date) {
        self.base = base
        self.rates = rates
        self.fetchedAt = fetchedAt
    }

    public var exchangeRates: ExchangeRates {
        let pairs = rates.compactMap { key, value in CurrencyCode(key).map { ($0, value) } }
        return ExchangeRates(
            base: base, rates: Dictionary(pairs, uniquingKeysWith: { first, _ in first }))
    }
}

extension DuesStore {
    static let rateLifetime: TimeInterval = 24 * 60 * 60

    private var rateFile: URL { directory.appending(path: "rates.json") }

    public func cachedRates() -> RateSnapshot? {
        guard let data = try? Data(contentsOf: rateFile) else { return nil }
        return try? JSONDecoder().decode(RateSnapshot.self, from: data)
    }

    /// 하루가 지났거나 `force`면 새로 받는다. 받지 못하면 오류를 던지고 마지막 환율은 그대로 둔다.
    @discardableResult
    public func refreshRates(
        force: Bool = false, now: Date = .now,
        fetch: @Sendable (URL) async throws -> Data = Frankfurter.fetch
    ) async throws -> RateSnapshot {
        if !force, let cached = cachedRates(), cached.isFresh(at: now) { return cached }
        let rates = try Frankfurter.decode(try await fetch(Frankfurter.url))
        let snapshot = RateSnapshot(base: Frankfurter.base, rates: rates, fetchedAt: now)
        try JSONEncoder().encode(snapshot).write(to: rateFile, options: .atomic)
        return snapshot
    }
}

extension RateSnapshot {
    func isFresh(at now: Date) -> Bool {
        // 시계를 되돌리면 받은 시각이 미래가 된다. 그 환율을 계속 새것으로 보지 않는다.
        (0..<DuesStore.rateLifetime).contains(now.timeIntervalSince(fetchedAt))
    }
}
