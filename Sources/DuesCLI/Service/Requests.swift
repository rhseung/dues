import DuesData
import Foundation

/// 추가와 수정에서 받은 값. 명령줄 옵션과 MCP 인자가 같은 뜻을 갖는다.
struct SubscriptionFields {
    private var values: [String: String] = [:]

    init() {}

    var isEmpty: Bool { values.isEmpty }

    subscript(_ field: SubscriptionField) -> String? {
        get { values[field.name] }
        set { values[field.name] = newValue }
    }

    func makeDraft(in library: Library) throws -> SubscriptionDraft {
        let name = try required(.name, "이")
        let amount = try required(.amount, "가")
        let start = try required(.start, "가")
        let currency = try self[.currency].map(Parse.currency) ?? library.preferences.baseCurrency
        var draft = SubscriptionDraft(
            name: name, price: try Parse.money(amount, currency), cycle: .monthly,
            startDay: try Parse.day(start, "start"))
        if let preset = ServicePreset.matching(name) { draft.fill(from: preset, in: library) }
        try apply(to: &draft, in: library)
        return draft
    }

    func apply(to draft: inout SubscriptionDraft, in library: Library) throws {
        let context = SubscriptionField.Context(fields: self, library: library)
        for field in SubscriptionField.all {
            if let value = self[field] { try field.apply(value, &draft, context) }
        }
    }

    private func required(_ field: SubscriptionField, _ particle: String) throws -> String {
        guard let value = self[field] else {
            throw ServiceError.invalid("\(field.jsonName)\(particle) 필요합니다.")
        }
        return value
    }
}

extension SubscriptionFields: Decodable {
    private struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }

        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    /// 키는 `convertFromSnakeCase`로 바뀌어 `SubscriptionField.name`과 같다.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        for field in SubscriptionField.all {
            let key = Key(stringValue: field.name)
            switch field.kind {
            case .text: self[field] = try container.decodeIfPresent(String.self, forKey: key)
            case .count:
                self[field] = try container.decodeIfPresent(Int.self, forKey: key).map(String.init)
            }
        }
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
        text == SubscriptionField.none ? nil : try day(text, field)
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

    static func count(_ text: String, _ field: String) throws -> Int {
        guard let count = Int(text) else {
            throw ServiceError.invalid("\(field)이 숫자가 아닙니다: \(text)")
        }
        return count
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
        if text == SubscriptionField.none { return nil }
        guard let url = URL(string: text), ["http", "https"].contains(url.scheme), url.host() != nil
        else { throw ServiceError.invalid("웹 주소가 아닙니다: \(text)") }
        return url
    }

    static func group(_ text: String, _ kind: String, _ choices: [(UUID, String)]) throws -> UUID? {
        if text == SubscriptionField.none { return nil }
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
