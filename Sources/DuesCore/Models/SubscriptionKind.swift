import Foundation

/// 표에서 골라 볼 수 있는 구독의 종류. 한 구독이 여러 종류에 들 수 있다.
public enum SubscriptionKind: CaseIterable, Sendable {
    case thisMonth, trial, yearly, foreign, shared, stopped

    /// `base`는 합계에 쓰는 통화다. 다른 통화로 내면 해외 결제로 본다.
    public func includes(
        _ subscription: Subscription, on today: CalendarDay, base: CurrencyCode
    ) -> Bool {
        let phase = subscription.phase(on: today)
        let isStopped = [.ended, .canceled, .archived].contains(phase)
        return switch self {
        case .thisMonth: !subscription.charges(in: today.yearMonth.days).isEmpty
        case .trial: phase == .trial
        case .yearly:
            !isStopped && [.yearly, .every(12, .month)].contains(subscription.cycle)
        case .foreign: !isStopped && subscription.prices.price(on: today).currency != base
        case .shared: !isStopped && subscription.people > 1
        case .stopped: isStopped
        }
    }
}
