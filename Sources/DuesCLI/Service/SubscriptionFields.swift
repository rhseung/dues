import DuesCLIText
import DuesCore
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
        let name = try required(.name, "error.required-name")
        let amount = try required(.amount, "error.required-amount")
        let start = try required(.start, "error.required-start")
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

    private func required(_ field: SubscriptionField, _ missing: String) throws -> String {
        guard let value = self[field] else {
            throw ServiceError.invalid(.copy(missing))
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
