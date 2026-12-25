import DuesData
import Foundation
import Observation

@Observable
final class AppModel {
    let store: DuesStore
    let settings: LocalSettings
    let navigation: Navigation
    private(set) var library = Library()
    private(set) var rates: RateSnapshot?
    private(set) var today: CalendarDay
    private(set) var lastSync: SyncEvent?
    var listFilter: UUID?

    @ObservationIgnored private let scheduler = ReminderScheduler()
    @ObservationIgnored private var backupTask: Task<Void, Never>?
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
                for await event in CloudSync.events { self?.lastSync = event }
            },
            Task { [weak self] in
                let changes = NotificationCenter.default.notifications(named: .NSCalendarDayChanged)
                for await _ in changes.map({ _ in () }) { self?.dayChanged() }
            },
            Task { [weak self] in
                for await _ in Device.wakes.map({ _ in () }) { self?.dayChanged() }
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

    /// 기본 통화로 바꾼 금액. 이미 기본 통화이거나 환율이 없으면 `nil`.
    func convertedText(_ money: Money) -> String? {
        let base = library.preferences.baseCurrency
        guard money.currency != base else { return nil }
        return rates?.exchangeRates.convert(money, to: base).map { "약 \(text($0))" }
    }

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
            AppAlert(error).show()
            return nil
        }
    }

    func refreshRates(force: Bool) async {
        do {
            rates = try await store.refreshRates(force: force)
        } catch {
            if force { AppAlert(title: "환율을 받지 못했어요", message: "마지막으로 받은 환율을 계속 써요.").show() }
        }
    }

    func rescheduleReminders() {
        scheduler.schedule(
            library.subscriptions, settings: settings.reminders, format: format)
    }

    /// 여러 번 이어서 바꿔도 멈춘 뒤에 한 번만 쓴다.
    func backUp() {
        backupTask?.cancel()
        guard settings.backsUpToICloudDrive, let directory = Backup.iCloudDriveDirectory
        else { return }
        backupTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            do {
                try Backup.write(library, to: directory, device: Device.uniqueName)
            } catch {
                AppAlert(title: "백업하지 못했어요", message: error.localizedDescription).show()
            }
        }
    }

    private func reload() {
        do {
            let fresh = try store.library()
            // iCloud 동기화 중에는 알림이 몰려온다. 바뀐 것이 없으면 화면과 알림 예약을 건드리지 않는다.
            guard fresh != library else { return }
            library = fresh
            if let listFilter, library.list(listFilter) == nil { self.listFilter = nil }
            rescheduleReminders()
            backUp()
        } catch {
            AppAlert(error).show()
        }
    }

    private func dayChanged() {
        today = CalendarDay(.now, in: .current)
        rescheduleReminders()
        Task { await refreshRates(force: false) }
    }
}
