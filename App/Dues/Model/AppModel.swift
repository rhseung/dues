import AppKit
import DuesData
import Observation

@Observable
final class AppModel {
    let store: DuesStore
    let settings: LocalSettings
    let navigation: Navigation
    private(set) var library = Library()
    private(set) var rates: RateSnapshot?
    private(set) var today: CalendarDay
    var listFilter: UUID?
    var alert: AppAlert?

    @ObservationIgnored private let scheduler = ReminderScheduler()
    @ObservationIgnored private var watchers: [Task<Void, Never>] = []

    init(store: DuesStore, settings: LocalSettings) {
        self.store = store
        self.settings = settings
        let today = CalendarDay(.now, in: .current)
        self.today = today
        navigation = Navigation(month: today.yearMonth)
        rates = store.cachedRates()
        reload()
    }

    func start() {
        guard watchers.isEmpty else { return }
        watchers = [
            Task { [weak self, store] in
                for await _ in store.changes { self?.reload() }
            },
            Task { [weak self] in
                let changes = NotificationCenter.default.notifications(named: .NSCalendarDayChanged)
                for await _ in changes.map({ _ in () }) { self?.dayChanged() }
            },
            Task { [weak self] in
                // 잠자는 동안에는 날짜 변경 알림이 오지 않을 수 있다.
                let wakes = NSWorkspace.shared.notificationCenter
                    .notifications(named: NSWorkspace.didWakeNotification)
                for await _ in wakes.map({ _ in () }) { self?.dayChanged() }
            },
            Task { [weak self] in
                while !Task.isCancelled {
                    await self?.refreshRates(force: false)
                    try? await Task.sleep(for: .seconds(3600))
                }
            },
        ]
    }

    // MARK: - 읽기

    var visibleSubscriptions: [Subscription] {
        guard let listFilter else { return library.subscriptions }
        return library.subscriptions.filter { $0.listID == listFilter }
    }

    var calculator: SpendingCalculator { calculator(for: visibleSubscriptions) }

    func calculator(for subscriptions: [Subscription]) -> SpendingCalculator {
        let currency = library.preferences.baseCurrency
        return SpendingCalculator(
            subscriptions: subscriptions,
            rates: rates?.exchangeRates ?? ExchangeRates(base: currency, rates: [:]),
            currency: currency)
    }

    var format: MoneyFormat {
        MoneyFormat(
            locale: .current, hidesDecimals: settings.hidesDecimals,
            abbreviates: settings.abbreviates)
    }

    func text(_ money: Money) -> String { format.string(money) }

    func compactText(_ money: Money) -> String {
        MoneyFormat(locale: .current, hidesDecimals: true, abbreviates: true).string(money)
    }

    // MARK: - 바꾸기

    /// 실패하면 경고를 띄우고 `nil`을 돌려준다.
    @discardableResult
    func perform<Result>(_ action: (DuesStore) throws -> Result) -> Result? {
        do {
            let result = try action(store)
            reload()
            return result
        } catch {
            alert = AppAlert(error)
            return nil
        }
    }

    func refreshRates(force: Bool) async {
        do {
            rates = try await store.refreshRates(force: force)
        } catch {
            if force { alert = AppAlert(title: "환율을 받지 못했어요", message: "마지막으로 받은 환율을 계속 써요.") }
        }
    }

    func rescheduleReminders() {
        scheduler.schedule(
            library.subscriptions, settings: settings.reminders, format: format)
    }

    private func reload() {
        do {
            let fresh = try store.library()
            // iCloud 동기화 중에는 알림이 몰려온다. 바뀐 것이 없으면 화면과 알림 예약을 건드리지 않는다.
            guard fresh != library else { return }
            library = fresh
            if let listFilter, library.list(listFilter) == nil { self.listFilter = nil }
            rescheduleReminders()
        } catch {
            alert = AppAlert(error)
        }
    }

    private func dayChanged() {
        today = CalendarDay(.now, in: .current)
        rescheduleReminders()
        Task { await refreshRates(force: false) }
    }
}

struct AppAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String

    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    init(_ error: any Error) {
        switch error {
        case StoreError.duplicate(let name, let day, _):
            self.init(title: "이미 있는 구독이에요", message: "\(name) 구독이 \(day.longText) 시작으로 있어요.")
        case StoreError.notFound:
            self.init(title: "구독을 찾을 수 없어요", message: "다른 곳에서 지워졌을 수 있어요.")
        case StoreError.invalid, StoreError.emptyName:
            self.init(title: "저장할 수 없어요", message: "입력한 값을 확인하세요.")
        default:
            self.init(title: "문제가 생겼어요", message: error.localizedDescription)
        }
    }
}
