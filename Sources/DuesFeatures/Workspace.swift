import DuesCore
import DuesData
import Foundation
import Observation

/// 화면 모델이 함께 읽고 바꾸는 데이터. 저장소를 바꾸는 일은 모두 `perform`을 거친다.
@MainActor @Observable
public final class Workspace {
    public let store: DuesStore
    public private(set) var library = Library()
    public private(set) var rates: RateSnapshot?
    public var today: CalendarDay
    /// 사이드바에서 고른 목록. `nil`이면 모든 구독이다.
    public var listFilter: UUID?

    @ObservationIgnored public var onChange: () -> Void = {}
    @ObservationIgnored public var onError: (any Error) -> Void = { _ in }

    /// `reload()`를 부르기 전에는 비어 있다. 먼저 `onChange`와 `onError`를 정한다.
    public init(store: DuesStore, today: CalendarDay) {
        self.store = store
        self.today = today
        rates = store.cachedRates()
    }

    // MARK: - 읽기

    public var visibleSubscriptions: [Subscription] {
        guard let listFilter else { return library.subscriptions }
        return library.subscriptions.filter { $0.listID == listFilter }
    }

    public func calculator(for subscriptions: [Subscription]) -> SpendingCalculator {
        let currency = library.preferences.baseCurrency
        return SpendingCalculator(
            subscriptions: subscriptions,
            rates: rates?.exchangeRates ?? ExchangeRates(base: currency, rates: [:]),
            currency: currency)
    }

    // MARK: - 바꾸기

    /// 실패하면 `onError`로 알리고 `nil`을 돌려준다.
    @discardableResult
    public func perform<Result>(_ action: (DuesStore) throws -> Result) -> Result? {
        do {
            let result = try action(store)
            reload()
            return result
        } catch {
            onError(error)
            return nil
        }
    }

    public func reload() {
        do {
            let fresh = try store.library()
            // iCloud 동기화 중에는 알림이 몰려온다. 바뀐 것이 없으면 화면과 알림 예약을 건드리지 않는다.
            guard fresh != library else { return }
            library = fresh
            if let listFilter, library.list(listFilter) == nil { self.listFilter = nil }
            onChange()
        } catch {
            onError(error)
        }
    }

    public func refreshRates(force: Bool) async throws {
        rates = try await store.refreshRates(force: force)
    }
}
