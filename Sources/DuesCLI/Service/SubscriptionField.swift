import DuesCore
import DuesData
import Foundation

/// 추가와 수정에서 받는 값 하나. 명령줄 옵션, MCP 도구의 스키마, 값을 읽는 방법이 모두 이 선언을 따른다.
///
/// 필드를 더하려면 `all`에 한 줄을 넣고 `DetailOptions`에 옵션을 만든다. 빠뜨리면 `FieldTests`가 실패한다.
struct SubscriptionField: Sendable {
    enum Kind: Sendable {
        case text
        case count(ClosedRange<Int>)
    }

    struct Context {
        let fields: SubscriptionFields
        let library: Library
    }

    /// Swift에서 쓰는 이름. `trialEnd`는 명령줄에서 `--trial-end`, MCP에서 `trial_end`가 된다.
    let name: String
    let kind: Kind
    /// 명령줄 도움말.
    let help: String
    /// MCP 스키마의 설명.
    let description: String?
    let isRequired: Bool
    let apply: @Sendable (String, inout SubscriptionDraft, Context) throws -> Void

    var optionName: String { words(joinedBy: "-") }
    var jsonName: String { words(joinedBy: "_") }

    private init(
        _ name: String, _ kind: Kind = .text, help: String, description: String?,
        isRequired: Bool = false,
        apply: @escaping @Sendable (String, inout SubscriptionDraft, Context) throws -> Void
    ) {
        self.name = name
        self.kind = kind
        self.help = help
        self.description = description
        self.isRequired = isRequired
        self.apply = apply
    }

    private func words(joinedBy separator: String) -> String {
        name.replacing(/[A-Z]/) { separator + $0.output.lowercased() }
    }
}

extension SubscriptionField {
    /// 앞에서부터 차례로 적용한다.
    static let all: [Self] = [
        name, amount, currency, start, every, trialEnd, end, plannedCancel, list, category,
        paymentMethod, reminder, notes, cancelUrl, people,
    ]

    /// 값을 지우는 말.
    static let none = "none"

    static let name = Self(
        "name", help: "서비스 이름.", description: nil, isRequired: true
    ) { text, draft, _ in draft.name = text }

    static let amount: Self = .init(
        "amount", help: "한 번에 내는 금액. 쉼표 없이 적습니다.",
        description: "한 번에 내는 금액. 쉼표 없이. 예: 17000, 9.99", isRequired: true
    ) { text, draft, context in
        let currency = try context.fields[currency].map(Parse.currency) ?? draft.price.currency
        draft.price = try Parse.money(text, currency)
    }

    static let currency: Self = .init(
        "currency", help: "통화 코드. 추가할 때 없으면 기본 통화.",
        description: "ISO 통화 코드. 추가할 때 없으면 기본 통화"
    ) { text, draft, context in
        // 금액도 함께 받았으면 `amount`가 이미 이 통화로 읽었다.
        guard context.fields[amount] == nil else { return }
        draft.price = try Parse.money(draft.price.plainText, try Parse.currency(text))
    }

    static let start = Self(
        "start", help: "시작일. yyyy-MM-dd.", description: "시작일. yyyy-MM-dd", isRequired: true
    ) { text, draft, _ in draft.startDay = try Parse.day(text, "start") }

    static let every = Self(
        "every", help: "결제 주기. once, 1month, 1year, 2week, 30day.",
        description: "once 또는 숫자와 단위. 예: 1month, 1year, 2week, 30day. 추가할 때 없으면 1month"
    ) { text, draft, _ in draft.cycle = try Parse.cycle(text) }

    static let trialEnd = Self(
        "trialEnd", help: "체험 종료일. 이날 처음 결제합니다. 지우려면 none.",
        description: "체험 종료일. 이날 처음 결제한다. none이면 지운다"
    ) { text, draft, _ in draft.trialEndDay = try Parse.optionalDay(text, "trial_end") }

    static let end = Self(
        "end", help: "마지막으로 결제할 수 있는 날. 지우려면 none.",
        description: "마지막으로 결제할 수 있는 날. none이면 지운다"
    ) { text, draft, _ in draft.endDay = try Parse.optionalDay(text, "end") }

    static let plannedCancel = Self(
        "plannedCancel", help: "해지할 예정인 날. 앱이 이날 전에 알립니다. 지우려면 none.",
        description: "해지할 예정인 날. 앱이 이날 전에 알리고, 결제는 해지할 때까지 이어진다. none이면 지운다"
    ) { text, draft, _ in
        draft.plannedCancelDay = try Parse.optionalDay(text, "planned_cancel")
    }

    static let list = Self(
        "list", help: "목록 이름. 지우려면 none.", description: "목록 이름. none이면 지운다"
    ) { text, draft, context in
        draft.listID = try Parse.group(text, "목록", context.library.lists.map { ($0.id, $0.name) })
    }

    static let category = Self(
        "category", help: "카테고리 이름. 지우려면 none.", description: "카테고리 이름. none이면 지운다"
    ) { text, draft, context in
        draft.categoryID = try Parse.group(
            text, "카테고리", context.library.categories.map { ($0.id, $0.name) })
    }

    static let paymentMethod = Self(
        "paymentMethod", help: "결제 수단 이름. 지우려면 none.",
        description: "결제 수단 이름. none이면 지운다"
    ) { text, draft, context in
        draft.paymentMethodID = try Parse.group(
            text, "결제 수단", context.library.paymentMethods.map { ($0.id, $0.name) })
    }

    static let reminder = Self(
        "reminder", help: "default, off, 또는 며칠 전에 알릴지.",
        description: "default, off, 또는 며칠 전인지 숫자"
    ) { text, draft, _ in draft.reminder = try Parse.reminder(text) }

    static let notes = Self(
        "notes", help: "메모. 지우려면 none.", description: "none이면 지운다"
    ) { text, draft, _ in draft.notes = text == none ? "" : text }

    static let cancelUrl = Self(
        "cancelUrl", help: "해지 페이지 주소. 지우려면 none.",
        description: "해지 페이지 주소. none이면 지운다"
    ) { text, draft, _ in draft.cancelURL = try Parse.url(text) }

    static let people = Self(
        "people", .count(SubscriptionDraft.allowedPeople),
        help: "함께 내는 인원. 1부터 20. 금액은 나누기 전 금액으로 적습니다.",
        description: "나를 포함해 나눠 내는 사람 수. amount는 나누기 전 금액이고, 결제 내역과 합계는 내 몫으로 계산한다"
    ) { text, draft, _ in draft.people = try Parse.count(text, "people") }
}
