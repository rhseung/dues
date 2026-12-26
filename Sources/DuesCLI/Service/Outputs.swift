import DuesData
import Foundation

// 여기 있는 이름과 모양은 공개 약속이다. 값이 없는 항목은 JSON에서 빠진다.

struct AmountOutput: Encodable {
    let amount: String
    let currency: String

    init(_ money: Money) {
        amount = money.plainText
        currency = money.currency.rawValue
    }

    var text: String { "\(amount) \(currency)" }
}

struct TotalOutput: Encodable {
    let amount: String
    let currency: String
    /// 환율이 없어 합계에서 빠진 통화.
    let missingRates: [String]

    init(_ total: Total) {
        amount = total.money.plainText
        currency = total.money.currency.rawValue
        missingRates = total.missingRates.map(\.rawValue).sorted()
    }

    var text: String {
        missingRates.isEmpty
            ? "\(amount) \(currency)"
            : "\(amount) \(currency) (환율이 없어 빠진 통화: \(missingRates.joined(separator: ", ")))"
    }
}

struct ChargeOutput: Encodable {
    let subscriptionId: String
    let name: String
    let date: String
    let amount: String
    let currency: String
}

struct SubscriptionOutput: Encodable {
    let id: String
    let name: String
    let status: String
    let amount: String
    let currency: String
    let cycle: String
    let startDate: String
    let trialEndDate: String?
    let endDate: String?
    /// 해지하려고 정해 둔 날. 아직 해지한 것은 아니다.
    let plannedCancelDate: String?
    let statusDate: String?
    let nextChargeDate: String?
    let list: String?
    let category: String?
    let paymentMethod: String?
    let reminder: String
    let notes: String?
    let cancelUrl: String?
    /// 나눠 낼 때만 나온다. `amount`는 나누기 전 금액이고 `myAmount`가 내 몫이다.
    let people: Int?
    let myAmount: String?

    init(_ subscription: Subscription, in library: Library, today: CalendarDay) {
        id = subscription.id.uuidString
        name = subscription.name
        status = subscription.phase(on: today).rawValue
        let price = subscription.prices.price(on: today)
        amount = price.plainText
        currency = price.currency.rawValue
        cycle = subscription.cycle.text
        startDate = subscription.startDay.iso
        trialEndDate = subscription.trialEndDay?.iso
        endDate = subscription.endDay?.iso
        plannedCancelDate = subscription.plannedCancelDay?.iso
        statusDate =
            switch subscription.status {
            case .active: nil
            case .canceled(let day), .archived(let day): day.iso
            }
        nextChargeDate = subscription.nextCharge(from: today)?.day.iso
        list = library.list(subscription.listID)?.name
        category = library.category(subscription.categoryID)?.name
        paymentMethod = library.paymentMethod(subscription.paymentMethodID)?.name
        reminder =
            switch subscription.reminder {
            case .standard: "default"
            case .off: "off"
            case .daysBefore(let days): String(days)
            }
        notes = subscription.notes.isEmpty ? nil : subscription.notes
        cancelUrl = subscription.cancelURL?.absoluteString
        let isShared = subscription.people > 1
        people = isShared ? subscription.people : nil
        myAmount = isShared ? subscription.share(on: today).plainText : nil
    }

    var line: String {
        [id, name, status, "\(amount) \(currency)", cycle, nextChargeDate ?? "-"]
            .joined(separator: "\t")
    }
}

struct ListOutput: Encodable { let subscriptions: [SubscriptionOutput] }

struct PriceOutput: Encodable {
    let from: String
    let amount: String
    let currency: String
}

struct DetailOutput: Encodable {
    let subscription: SubscriptionOutput
    let priceHistory: [PriceOutput]
    let monthlyEquivalent: AmountOutput
    let totalSpent: TotalOutput
}

struct UpcomingOutput: Encodable {
    let from: String
    let through: String
    let charges: [ChargeOutput]
    let total: TotalOutput
}

struct SummaryOutput: Encodable {
    let month: String
    let total: TotalOutput
    let charges: [ChargeOutput]
    /// 활성 구독을 한 달 기준으로 바꾼 합계.
    let monthlyEquivalent: TotalOutput
}

struct ChangeOutput: Encodable {
    /// `false`면 dry run이라 저장하지 않았다.
    let saved: Bool
    let subscription: SubscriptionOutput
}

enum Output {
    static func text(_ value: some Encodable) throws -> String {
        String(bytes: try json(value), encoding: .utf8) ?? ""
    }

    static func json(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }
}
