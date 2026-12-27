import DuesCore
import Foundation
import Testing

@testable import DuesData

@Suite struct RateTests {
    static let response = Data(
        """
        [{"date":"2026-12-24","base":"USD","quote":"KRW","rate":1337.76},
         {"date":"2026-12-24","base":"USD","quote":"JPY","rate":161.89},
         {"date":"2026-12-23","base":"USD","quote":"AAVE","rate":0.010855}]
        """.utf8)

    struct Offline: Error {}

    @Test func ratesAreFetchedOnceADay() async throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_798_000_000)
        let first = try await store.refreshRates(now: now) { _ in Self.response }
        #expect(
            first.exchangeRates.convert(Money(minorUnits: 1_000, currency: .usd), to: .krw)
                == won(13_378))
        #expect(first.rates["AAVE"] == nil)
        let later = now.addingTimeInterval(3_600)
        let cached = try await store.refreshRates(now: later) { _ in throw Offline() }
        #expect(cached == first)
        let forced = try await store.refreshRates(force: true, now: later) { _ in Self.response }
        #expect(forced.fetchedAt == later)
    }

    @Test func failureKeepsTheLastRates() async throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_798_000_000)
        let first = try await store.refreshRates(now: now) { _ in Self.response }
        await #expect(throws: Offline.self) {
            try await store.refreshRates(now: now.addingTimeInterval(90_000)) { _ in
                throw Offline()
            }
        }
        await #expect(throws: (any Error).self) {
            try await store.refreshRates(force: true, now: now) { _ in Data("[]".utf8) }
        }
        #expect(store.cachedRates() == first)
    }
}
