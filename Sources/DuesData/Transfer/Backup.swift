import Foundation

/// 저장소 전체를 담는 JSON 파일. 예전 백업을 계속 읽어야 하므로 필드는 추가만 한다.
public enum Backup {
    static let version = 1

    public static func data(_ library: Library, now: Date) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(BackupFile(library, now: now))
    }

    public static func library(from data: Data) throws -> Library {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        struct Header: Decodable { let version: Int }
        guard let header = try? decoder.decode(Header.self, from: data) else {
            throw ImportError.unreadable
        }
        guard header.version <= version else { throw ImportError.newerBackup }
        do {
            return try decoder.decode(BackupFile.self, from: data).library
        } catch {
            throw ImportError.unreadable
        }
    }

    /// iCloud Drive의 Dues 폴더. iCloud Drive를 끈 Mac이면 `nil`.
    public static var iCloudDriveDirectory: URL? {
        let drive = URL.userLibraryDirectory.appending(
            path: "Mobile Documents/com~apple~CloudDocs")
        guard FileManager.default.fileExists(atPath: drive.path(percentEncoded: false)) else {
            return nil
        }
        return drive.appending(path: "Dues", directoryHint: .isDirectory)
    }

    /// 파일 이름에 Mac을 구분하는 값을 넣는다. 두 Mac이 한 파일을 쓰면 서로의 백업을 덮어쓴다.
    /// 비어 있는 저장소로는 덮어쓰지 않는다. 데이터를 지운 직후가 백업이 가장 필요한 때다.
    @discardableResult
    public static func write(
        _ library: Library, to directory: URL, device: String, now: Date = .now
    ) throws -> Bool {
        guard !library.subscriptions.isEmpty else { return false }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let safe = device.map { $0.isLetter || $0.isNumber ? $0 : "-" }
        let file = directory.appending(path: "Dues-\(String(safe)).json")
        try data(library, now: now).write(to: file, options: .atomic)
        return true
    }
}

struct BackupFile: Codable {
    struct Price: Codable {
        let amount: String
        let currency: CurrencyCode
        var from: CalendarDay?
    }

    struct Entry: Codable {
        let id: UUID
        let name: String
        let price: Price
        let priceChanges: [Price]
        let cycle: BillingCycle
        let startDay: CalendarDay
        let trialEndDay: CalendarDay?
        let endDay: CalendarDay?
        let status: String
        let statusDay: CalendarDay?
        let listID: UUID?
        let categoryID: UUID?
        let paymentMethodID: UUID?
        let iconSymbol: String?
        let iconColor: String?
        /// 없으면 기본값, -1이면 끔.
        let reminderDays: Int?
        let notes: String
        let cancelURL: URL?
        var iconImage: Data?
        /// 없으면 혼자 낸다.
        var people: Int?
        var plannedCancelDay: CalendarDay?
    }

    struct Group: Codable {
        let id: UUID
        let name: String
        let order: Int
        var color: String?
        var last4: String?
        var pattern: String?
    }

    let version: Int
    let exportedAt: Date
    let baseCurrency: CurrencyCode
    let favoriteCurrencies: [CurrencyCode]
    let lists: [Group]
    let categories: [Group]
    let paymentMethods: [Group]
    let subscriptions: [Entry]
}

extension BackupFile {
    init(_ library: Library, now: Date) {
        version = Backup.version
        exportedAt = now
        baseCurrency = library.preferences.baseCurrency
        favoriteCurrencies = library.preferences.favoriteCurrencies
        lists = library.lists.map { Group(id: $0.id, name: $0.name, order: $0.order) }
        categories = library.categories.map {
            Group(id: $0.id, name: $0.name, order: $0.order, color: $0.colorHex)
        }
        paymentMethods = library.paymentMethods.map {
            Group(
                id: $0.id, name: $0.name, order: $0.order, color: $0.colorHex, last4: $0.last4,
                pattern: $0.pattern.rawValue)
        }
        subscriptions = library.subscriptions.map(Entry.init)
    }

    var library: Library {
        get throws {
            var library = Library()
            library.preferences.baseCurrency = baseCurrency
            library.preferences.favoriteCurrencies = favoriteCurrencies
            library.lists = lists.map {
                SubscriptionList(id: $0.id, name: $0.name, order: $0.order)
            }
            library.categories = categories.map {
                DuesCore.Category(
                    id: $0.id, name: $0.name, colorHex: $0.color ?? "8E8E93", order: $0.order)
            }
            library.paymentMethods = paymentMethods.map {
                PaymentMethod(
                    id: $0.id, name: $0.name, last4: $0.last4, colorHex: $0.color,
                    pattern: $0.pattern.flatMap(PaymentMethod.Pattern.init), order: $0.order)
            }
            library.subscriptions = try subscriptions.map { try $0.subscription }
            return library
        }
    }
}

extension BackupFile.Price {
    init(_ money: Money, from day: CalendarDay? = nil) {
        self.init(amount: money.plainText, currency: money.currency, from: day)
    }

    var money: Money {
        get throws {
            guard let money = Decimal(strict: amount).flatMap({ Money($0, currency) }) else {
                throw ImportError.unreadable
            }
            return money
        }
    }
}

extension BackupFile.Entry {
    init(_ source: Subscription) {
        let (status, statusDay) =
            switch source.status {
            case .active: ("active", CalendarDay?.none)
            case .canceled(let day): ("canceled", day)
            case .archived(let day): ("archived", day)
            }
        let reminderDays: Int? =
            switch source.reminder {
            case .standard: nil
            case .off: -1
            case .daysBefore(let days): days
            }
        self.init(
            id: source.id, name: source.name, price: .init(source.prices.initial),
            priceChanges: source.prices.changes.map { .init($0.price, from: $0.effectiveDay) },
            cycle: source.cycle, startDay: source.startDay, trialEndDay: source.trialEndDay,
            endDay: source.endDay, status: status, statusDay: statusDay, listID: source.listID,
            categoryID: source.categoryID, paymentMethodID: source.paymentMethodID,
            iconSymbol: source.icon.symbol, iconColor: source.icon.colorHex,
            reminderDays: reminderDays, notes: source.notes, cancelURL: source.cancelURL,
            iconImage: source.icon.image, people: source.people > 1 ? source.people : nil,
            plannedCancelDay: source.plannedCancelDay)
    }

    var subscription: Subscription {
        get throws {
            let changes = try priceChanges.map { change in
                guard let day = change.from else { throw ImportError.unreadable }
                return PriceChange(effectiveDay: day, price: try change.money)
            }
            let status: Subscription.Status =
                switch (status, statusDay) {
                case ("canceled", let day?): .canceled(on: day)
                case ("archived", let day?): .archived(on: day)
                default: .active
                }
            let reminder: Reminder =
                reminderDays.map { $0 < 0 ? .off : .daysBefore($0) } ?? .standard
            return Subscription(
                id: id, name: name,
                prices: PriceHistory(initial: try price.money, changes: changes), cycle: cycle,
                startDay: startDay, trialEndDay: trialEndDay, endDay: endDay, status: status,
                listID: listID, categoryID: categoryID, paymentMethodID: paymentMethodID,
                icon: ServiceIcon(symbol: iconSymbol, colorHex: iconColor, image: iconImage),
                reminder: reminder, notes: notes, cancelURL: cancelURL, people: people ?? 1,
                plannedCancelDay: plannedCancelDay)
        }
    }
}
