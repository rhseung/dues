import DuesCore
import Foundation
import SwiftData

extension SubscriptionRecord {
    /// 읽을 수 없는 기록이면 `nil`. 더 새로운 버전의 앱이 iCloud로 보낸 값일 수 있다.
    func subscription(changes: [PriceChangeRecord]) -> Subscription? {
        guard let currency = CurrencyCode(currency), let cycle = BillingCycle(text: cycle),
            let startDay = CalendarDay(iso: startDay)
        else { return nil }
        let history = PriceHistory(
            initial: Money(minorUnits: initialAmount, currency: currency),
            changes: changes.sorted { $0.updatedAt < $1.updatedAt }.compactMap(\.change))
        return Subscription(
            id: id, name: name, prices: history, cycle: cycle, startDay: startDay,
            trialEndDay: trialEndDay.flatMap(CalendarDay.init(iso:)),
            endDay: endDay.flatMap(CalendarDay.init(iso:)), status: subscriptionStatus,
            listID: listID, categoryID: categoryID, paymentMethodID: paymentMethodID,
            icon: ServiceIcon(symbol: iconSymbol, colorHex: iconColor, image: iconImage),
            reminder: reminder, notes: notes, cancelURL: cancelURL.flatMap(URL.init(string:)),
            people: people,
            plannedCancelDay: plannedCancelDay.flatMap(CalendarDay.init(iso:)))
    }

    func apply(_ subscription: Subscription, now: Date) {
        name = subscription.name
        initialAmount = subscription.prices.initial.minorUnits
        currency = subscription.prices.initial.currency.rawValue
        cycle = subscription.cycle.text
        startDay = subscription.startDay.iso
        trialEndDay = subscription.trialEndDay?.iso
        endDay = subscription.endDay?.iso
        plannedCancelDay = subscription.plannedCancelDay?.iso
        (status, statusDay) =
            switch subscription.status {
            case .active: ("active", nil)
            case .canceled(let day): ("canceled", day.iso)
            case .archived(let day): ("archived", day.iso)
            }
        listID = subscription.listID
        categoryID = subscription.categoryID
        paymentMethodID = subscription.paymentMethodID
        iconSymbol = subscription.icon.symbol
        iconColor = subscription.icon.colorHex
        iconImage = subscription.icon.image
        reminderDays =
            switch subscription.reminder {
            case .standard: nil
            case .off: -1
            case .daysBefore(let days): days
            }
        notes = subscription.notes
        cancelURL = subscription.cancelURL?.absoluteString
        people = subscription.people
        updatedAt = now
    }

    private var subscriptionStatus: Subscription.Status {
        guard let day = statusDay.flatMap(CalendarDay.init(iso:)) else { return .active }
        switch status {
        case "canceled": return .canceled(on: day)
        case "archived": return .archived(on: day)
        default: return .active
        }
    }

    private var reminder: Reminder {
        guard let reminderDays else { return .standard }
        return reminderDays < 0 ? .off : .daysBefore(reminderDays)
    }
}

extension PriceChangeRecord {
    var change: PriceChange? {
        guard let day = CalendarDay(iso: effectiveDay), let currency = CurrencyCode(currency)
        else { return nil }
        return PriceChange(
            effectiveDay: day, price: Money(minorUnits: amount, currency: currency))
    }
}
