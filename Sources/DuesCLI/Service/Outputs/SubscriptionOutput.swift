import DuesCore
import DuesData
import Foundation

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
