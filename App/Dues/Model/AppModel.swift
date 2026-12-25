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
                try Backup.write(
                    library, to: directory, device: Host.current().localizedName ?? "Mac")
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

struct AppAlert {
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
        case ImportError.unreadable:
            self.init(title: "파일을 읽을 수 없어요", message: "다른 형식이거나 파일이 손상됐을 수 있어요.")
        case ImportError.missingColumn(let column):
            self.init(title: "\(column) 열이 없어요", message: "첫 줄에 이름과 금액 열의 제목이 있어야 해요.")
        case ImportError.nothingFound:
            self.init(title: "구독을 찾지 못했어요", message: "구독 이름과 결제일이 보이는 파일인지 확인하세요.")
        case ImportError.newerBackup:
            self.init(title: "더 새로운 버전의 백업이에요", message: "Dues를 업데이트한 다음 다시 시도하세요.")
        case StoreError.invalid, StoreError.emptyName:
            self.init(title: "저장할 수 없어요", message: "입력한 값을 확인하세요.")
        default:
            self.init(title: "문제가 생겼어요", message: error.localizedDescription)
        }
    }

    // 설정 창이나 시트에서도, 메인 창이 닫혀 있어도 보여야 해서 창에 붙이지 않는다.
    func show() {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }
}
