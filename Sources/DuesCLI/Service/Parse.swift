import DuesCLIText
import DuesCore
import Foundation

enum Parse {
    static func day(_ text: String, _ field: String) throws -> CalendarDay {
        guard let day = CalendarDay(iso: text) else {
            throw ServiceError.invalid(
                .copy("error.day", field, text), hint: .copy("error.day-hint"))
        }
        return day
    }

    static func optionalDay(_ text: String, _ field: String) throws -> CalendarDay? {
        text == SubscriptionField.none ? nil : try day(text, field)
    }

    static func month(_ text: String) throws -> YearMonth {
        guard let month = YearMonth(iso: text) else {
            throw ServiceError.invalid(.copy("error.month", text), hint: .copy("error.month-hint"))
        }
        return month
    }

    static func currency(_ text: String) throws -> CurrencyCode {
        guard let code = CurrencyCode(text) else {
            throw ServiceError.invalid(
                .copy("error.currency", text), hint: .copy("error.currency-hint"))
        }
        return code
    }

    static func money(_ text: String, _ currency: CurrencyCode) throws -> Money {
        guard let amount = Decimal(strict: text) else {
            throw ServiceError.invalid(
                .copy("error.amount", text), hint: .copy("error.amount-hint"))
        }
        guard let money = Money(amount, currency) else {
            throw ServiceError.invalid(
                .copy("error.amount-digits", currency.rawValue, text),
                hint: .copy(
                    "error.amount-digits-hint", currency.rawValue,
                    String(currency.minorUnitDigits)))
        }
        return money
    }

    static func count(_ text: String, _ field: String) throws -> Int {
        guard let count = Int(text) else {
            throw ServiceError.invalid(.copy("error.count", field, text))
        }
        return count
    }

    static func cycle(_ text: String) throws -> BillingCycle {
        guard let cycle = BillingCycle(text: text) else {
            throw ServiceError.invalid(
                .copy("error.cycle", text), hint: .copy("error.cycle-hint"))
        }
        return cycle
    }

    static func reminder(_ text: String) throws -> Reminder {
        switch text {
        case "default": return .standard
        case "off": return .off
        default:
            guard let days = Int(text) else {
                throw ServiceError.invalid(
                    .copy("error.reminder", text), hint: .copy("error.reminder-hint"))
            }
            return .daysBefore(days)
        }
    }

    static func url(_ text: String) throws -> URL? {
        if text == SubscriptionField.none { return nil }
        guard let url = URL(string: text), ["http", "https"].contains(url.scheme), url.host() != nil
        else { throw ServiceError.invalid(.copy("error.url", text)) }
        return url
    }

    static func group(
        _ text: String, _ missing: String, _ choices: [(UUID, String)]
    ) throws -> UUID? {
        if text == SubscriptionField.none { return nil }
        if let match = choices.first(where: { $0.1 == text || $0.0.uuidString == text }) {
            return match.0
        }
        let names = choices.map(\.1).joined(separator: ", ")
        throw ServiceError.invalid(
            .copy(missing, text),
            hint: names.isEmpty
                ? .copy("error.no-choices-hint") : .copy("error.choices-hint", names))
    }

    static func status(_ text: String, on day: CalendarDay) throws -> Subscription.Status {
        switch text {
        case "active": return .active
        case "canceled": return .canceled(on: day)
        case "archived": return .archived(on: day)
        default:
            throw ServiceError.invalid(
                .copy("error.status", text), hint: .copy("error.status-hint"))
        }
    }

    static func phase(_ text: String) throws -> Subscription.Phase {
        guard let phase = Subscription.Phase(rawValue: text) else {
            let all = Subscription.Phase.allCases.map(\.rawValue).joined(separator: ", ")
            throw ServiceError.invalid(
                .copy("error.status", text), hint: .copy("error.choices-hint", all))
        }
        return phase
    }
}
