import DuesData
import Foundation

/// 추가와 수정에서 받는 값. 명령줄 옵션과 MCP 인자가 같은 뜻을 갖도록 한곳에서 해석한다.
struct SubscriptionFields: Decodable, Equatable {
    var name: String?
    var amount: String?
    var currency: String?
    var every: String?
    var start: String?
    var trialEnd: String?
    var end: String?
    var list: String?
    var category: String?
    var paymentMethod: String?
    var reminder: String?
    var notes: String?
    var cancelUrl: String?
    var people: Int?

    /// 값을 지우는 말.
    static let none = "none"

    func makeDraft(in library: Library) throws -> SubscriptionDraft {
        guard let name else { throw ServiceError.invalid("name이 필요합니다.") }
        guard let amount else { throw ServiceError.invalid("amount가 필요합니다.") }
        guard let start else { throw ServiceError.invalid("start가 필요합니다.") }
        let currency =
            try currency.map(Parse.currency) ?? library.preferences.baseCurrency
        var draft = SubscriptionDraft(
            name: name, price: try Parse.money(amount, currency), cycle: .monthly,
            startDay: try Parse.day(start, "start"))
        if let preset = ServicePreset.matching(name) {
            draft.icon = preset.icon
            draft.categoryID = library.categories.first { $0.name == preset.categoryName }?.id
        }
        try applyRest(to: &draft, in: library)
        return draft
    }

    func apply(to draft: inout SubscriptionDraft, in library: Library) throws {
        if let name { draft.name = name }
        if amount != nil || currency != nil {
            let currency = try currency.map(Parse.currency) ?? draft.price.currency
            draft.price = try Parse.money(amount ?? draft.price.plainText, currency)
        }
        if let start { draft.startDay = try Parse.day(start, "start") }
        try applyRest(to: &draft, in: library)
    }

    private func applyRest(to draft: inout SubscriptionDraft, in library: Library) throws {
        if let every { draft.cycle = try Parse.cycle(every) }
        if let trialEnd { draft.trialEndDay = try Parse.optionalDay(trialEnd, "trial_end") }
        if let end { draft.endDay = try Parse.optionalDay(end, "end") }
        if let list {
            draft.listID = try Parse.group(list, "목록", library.lists.map { ($0.id, $0.name) })
        }
        if let category {
            draft.categoryID = try Parse.group(
                category, "카테고리", library.categories.map { ($0.id, $0.name) })
        }
        if let paymentMethod {
            draft.paymentMethodID = try Parse.group(
                paymentMethod, "결제 수단", library.paymentMethods.map { ($0.id, $0.name) })
        }
        if let reminder { draft.reminder = try Parse.reminder(reminder) }
        if let notes { draft.notes = notes == Self.none ? "" : notes }
        if let cancelUrl { draft.cancelURL = try Parse.url(cancelUrl) }
        if let people { draft.people = people }
    }
}

enum Parse {
    static func day(_ text: String, _ field: String) throws -> CalendarDay {
        guard let day = CalendarDay(iso: text) else {
            throw ServiceError.invalid(
                "\(field)가 올바른 날짜가 아닙니다: \(text)", hint: "2026-12-25처럼 적으세요.")
        }
        return day
    }

    static func optionalDay(_ text: String, _ field: String) throws -> CalendarDay? {
        text == SubscriptionFields.none ? nil : try day(text, field)
    }

    static func month(_ text: String) throws -> YearMonth {
        guard let month = YearMonth(iso: text) else {
            throw ServiceError.invalid("month가 올바른 달이 아닙니다: \(text)", hint: "2026-12처럼 적으세요.")
        }
        return month
    }

    static func currency(_ text: String) throws -> CurrencyCode {
        guard let code = CurrencyCode(text) else {
            throw ServiceError.invalid("통화 코드가 아닙니다: \(text)", hint: "KRW, USD처럼 세 글자로 적으세요.")
        }
        return code
    }

    static func money(_ text: String, _ currency: CurrencyCode) throws -> Money {
        guard let amount = Decimal(strict: text) else {
            throw ServiceError.invalid("금액이 숫자가 아닙니다: \(text)", hint: "쉼표와 통화 기호 없이 적으세요.")
        }
        guard let money = Money(amount, currency) else {
            throw ServiceError.invalid(
                "\(currency.rawValue) 금액으로 쓸 수 없습니다: \(text)",
                hint: "\(currency.rawValue)는 소수점 아래 \(currency.minorUnitDigits)자리까지 쓸 수 있습니다.")
        }
        return money
    }

    static func cycle(_ text: String) throws -> BillingCycle {
        guard let cycle = BillingCycle(text: text) else {
            throw ServiceError.invalid(
                "결제 주기가 아닙니다: \(text)", hint: "once, 1month, 1year, 2week, 30day처럼 적으세요.")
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
                    "알림 값이 아닙니다: \(text)", hint: "default, off, 또는 며칠 전인지 숫자로 적으세요.")
            }
            return .daysBefore(days)
        }
    }

    static func url(_ text: String) throws -> URL? {
        if text == SubscriptionFields.none { return nil }
        guard let url = URL(string: text), ["http", "https"].contains(url.scheme), url.host() != nil
        else { throw ServiceError.invalid("웹 주소가 아닙니다: \(text)") }
        return url
    }

    static func group(_ text: String, _ kind: String, _ choices: [(UUID, String)]) throws -> UUID? {
        if text == SubscriptionFields.none { return nil }
        if let match = choices.first(where: { $0.1 == text || $0.0.uuidString == text }) {
            return match.0
        }
        let names = choices.map(\.1).joined(separator: ", ")
        throw ServiceError.invalid(
            "\(kind)이 없습니다: \(text)",
            hint: names.isEmpty ? "앱의 설정에서 먼저 추가하세요." : "쓸 수 있는 값: \(names)")
    }

    static func status(_ text: String, on day: CalendarDay) throws -> Subscription.Status {
        switch text {
        case "active": return .active
        case "canceled": return .canceled(on: day)
        case "archived": return .archived(on: day)
        default:
            throw ServiceError.invalid(
                "상태가 아닙니다: \(text)", hint: "active, canceled, archived 중 하나를 쓰세요.")
        }
    }

    static func phase(_ text: String) throws -> Subscription.Phase {
        guard let phase = Subscription.Phase(rawValue: text) else {
            let all = Subscription.Phase.allCases.map(\.rawValue).joined(separator: ", ")
            throw ServiceError.invalid("상태가 아닙니다: \(text)", hint: "쓸 수 있는 값: \(all)")
        }
        return phase
    }
}
