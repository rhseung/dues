import DuesCore
import Foundation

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
                    id: $0.id, name: $0.name,
                    colorHex: $0.color ?? DuesCore.Category.defaultColorHex, order: $0.order)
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
