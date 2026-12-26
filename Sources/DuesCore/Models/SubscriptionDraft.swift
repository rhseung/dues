import Foundation

/// 저장하기 전의 구독. 추가와 수정이 같은 값을 쓴다.
public struct SubscriptionDraft: Hashable, Sendable {
    public var name: String
    public var price: Money
    public var cycle: BillingCycle
    public var startDay: CalendarDay
    public var trialEndDay: CalendarDay?
    public var endDay: CalendarDay?
    public var plannedCancelDay: CalendarDay?
    public var listID: UUID?
    public var categoryID: UUID?
    public var paymentMethodID: UUID?
    public var icon = ServiceIcon(symbol: nil, colorHex: nil)
    public var reminder = Reminder.standard
    public var notes = ""
    public var cancelURL: URL?
    public var people = 1

    public static let allowedPeople = 1...20

    public init(name: String, price: Money, cycle: BillingCycle, startDay: CalendarDay) {
        self.name = name
        self.price = price
        self.cycle = cycle
        self.startDay = startDay
    }

    public init(_ subscription: Subscription, on today: CalendarDay) {
        self.init(
            name: subscription.name, price: subscription.prices.price(on: today),
            cycle: subscription.cycle, startDay: subscription.startDay)
        trialEndDay = subscription.trialEndDay
        endDay = subscription.endDay
        plannedCancelDay = subscription.plannedCancelDay
        listID = subscription.listID
        categoryID = subscription.categoryID
        paymentMethodID = subscription.paymentMethodID
        icon = subscription.icon
        reminder = subscription.reminder
        notes = subscription.notes
        cancelURL = subscription.cancelURL
        people = subscription.people
    }

    public enum Problem: Hashable, Sendable, CaseIterable {
        case emptyName, negativePrice, trialEndsBeforeStart, endsBeforeStart, badReminder
        case badPeople
    }

    public var problems: [Problem] {
        var result: [Problem] = []
        if trimmedName.isEmpty { result.append(.emptyName) }
        if price.minorUnits < 0 { result.append(.negativePrice) }
        if let trialEndDay, trialEndDay < startDay { result.append(.trialEndsBeforeStart) }
        if let endDay, endDay < startDay { result.append(.endsBeforeStart) }
        if case .daysBefore(let days) = reminder, !(0...30).contains(days) {
            result.append(.badReminder)
        }
        if !Self.allowedPeople.contains(people) { result.append(.badPeople) }
        return result
    }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 이름과 시작일이 같은 구독. 이름은 저장할 때처럼 앞뒤 공백을 빼고 비교한다.
    public func twin(in subscriptions: [Subscription]) -> Subscription? {
        subscriptions.first { $0.name == trimmedName && $0.startDay == startDay }
    }

    public func makeSubscription(id: UUID) -> Subscription {
        apply(to: nil, id: id, today: startDay)
    }

    public func updating(_ subscription: Subscription, on today: CalendarDay) -> Subscription {
        apply(to: subscription, id: subscription.id, today: today)
    }

    private func apply(to old: Subscription?, id: UUID, today: CalendarDay) -> Subscription {
        var prices = old?.prices ?? PriceHistory(initial: price)
        if prices.price(on: today) != price {
            // 고치기 전 시작일로도 결제된 적이 없으면 옛 금액은 낸 적이 없는 금액이다.
            let first = trialEndDay ?? startDay
            prices = prices.setting(
                price, from: today, firstChargeDay: max(first, old?.firstChargeDay ?? first))
        }
        return Subscription(
            id: id, name: trimmedName, prices: prices, cycle: cycle, startDay: startDay,
            trialEndDay: trialEndDay, endDay: endDay, status: old?.status ?? .active,
            listID: listID, categoryID: categoryID, paymentMethodID: paymentMethodID, icon: icon,
            reminder: reminder, notes: notes, cancelURL: cancelURL, people: people,
            plannedCancelDay: plannedCancelDay)
    }
}
