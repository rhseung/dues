import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Observation

@Observable
final class AppModel {
    let workspace: Workspace
    let settings: LocalSettings
    let navigation: Navigation
    let table: SubscriptionTableModel
    let stats: StatsModel
    private(set) var lastSync: SyncEvent?

    @ObservationIgnored private let scheduler = ReminderScheduler()
    @ObservationIgnored private var backupTask: Task<Void, Never>?
    @ObservationIgnored private var watchers: [Task<Void, Never>] = []

    init(store: DuesStore, settings: LocalSettings) {
        self.settings = settings
        workspace = Workspace(store: store, today: CalendarDay(.now, in: .current))
        navigation = Navigation(month: workspace.today.yearMonth)
        table = SubscriptionTableModel(in: workspace, labels: .shown)
        stats = StatsModel(in: workspace)
        workspace.onError = { AppAlert($0).show() }
        workspace.onChange = { [weak self] in
            self?.rescheduleReminders()
            self?.backUp()
        }
        workspace.reload()
    }

    func start() {
        guard watchers.isEmpty else { return }
        watchers = [
            Task { [workspace] in
                for await _ in workspace.store.changes { workspace.reload() }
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

    var library: Library { workspace.library }
    var rates: RateSnapshot? { workspace.rates }
    var today: CalendarDay { workspace.today }
    var visibleSubscriptions: [Subscription] { workspace.visibleSubscriptions }

    var listFilter: UUID? {
        get { workspace.listFilter }
        set { workspace.listFilter = newValue }
    }

    var calendar: CalendarModel { CalendarModel(in: workspace) }
    var menuBar: MenuBarModel { MenuBarModel(in: workspace) }

    func calculator(for subscriptions: [Subscription]) -> SpendingCalculator {
        workspace.calculator(for: subscriptions)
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
        return rates?.exchangeRates.convert(money, to: base).map {
            String(localized: .moneyApproximate(text($0)))
        }
    }

    func compactText(_ money: Money) -> String {
        MoneyFormat(locale: .current, hidesDecimals: true, abbreviates: true).string(money)
    }

    // MARK: - 바꾸기

    /// 실패하면 경고를 띄우고 `nil`을 돌려준다.
    @discardableResult
    func perform<Result>(_ action: (DuesStore) throws -> Result) -> Result? {
        workspace.perform(action)
    }

    func refreshRates(force: Bool) async {
        do {
            try await workspace.refreshRates(force: force)
        } catch {
            if force { AppAlert(title: .alertRatesTitle, message: .alertRatesMessage).show() }
        }
    }

    func rescheduleReminders() {
        scheduler.schedule(
            library.subscriptions, settings: settings.reminders, format: format)
    }

    /// 아직 묻지 않았을 때만 알림을 허용할지 묻는다.
    func allowReminders() {
        Task {
            _ = await ReminderScheduler.requestPermission()
            rescheduleReminders()
        }
    }

    /// 알림을 눌러 연 구독. 해지 페이지를 열 수 없으면 상세 화면을 연다.
    func openCancelPage(of id: UUID) {
        guard let subscription = library.subscription(id) else { return }
        Task {
            if let page = subscription.cancelURL, await Device.open(page) { return }
            navigation.show(id)
        }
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
                AppAlert(title: .alertBackupTitle, detail: error.localizedDescription).show()
            }
        }
    }

    private func dayChanged() {
        workspace.today = CalendarDay(.now, in: .current)
        rescheduleReminders()
        Task { await refreshRates(force: false) }
    }
}
