import Foundation

public struct Charge: Hashable, Sendable {
    public let subscriptionID: UUID
    public let day: CalendarDay
    /// 나눠 내는 구독이면 내 몫이다.
    public let price: Money
}

extension Subscription {
    public var firstChargeDay: CalendarDay { trialEndDay ?? startDay }

    /// 그날의 가격에서 내가 내는 몫.
    public func share(on day: CalendarDay) -> Money {
        prices.price(on: day).divided(by: people)
    }

    /// 결제가 일어날 수 있는 마지막 날. `nil`이면 끝이 없다.
    var lastPossibleDay: CalendarDay? {
        let stopped: CalendarDay? =
            switch status {
            case .active: nil
            case .canceled(let day), .archived(let day): day
            }
        return [endDay, stopped].compactMap(\.self).min()
    }

    public func charges(in days: ClosedRange<CalendarDay>) -> [Charge] {
        let upper = min(days.upperBound, lastPossibleDay ?? days.upperBound)
        var result: [Charge] = []
        var index = cycle.firstIndex(from: firstChargeDay, reaching: days.lowerBound)
        while let day = cycle.day(index, from: firstChargeDay), day <= upper {
            if day >= days.lowerBound {
                result.append(Charge(subscriptionID: id, day: day, price: share(on: day)))
            }
            index += 1
        }
        return result
    }

    public func nextCharge(from today: CalendarDay) -> Charge? {
        let index = cycle.firstIndex(from: firstChargeDay, reaching: today)
        guard let day = cycle.day(index, from: firstChargeDay), day >= today,
            day <= lastPossibleDay ?? day
        else { return nil }
        return Charge(subscriptionID: id, day: day, price: share(on: day))
    }

    /// 마지막으로 낸 결제의 기간에 `day`가 드는지. 한 번만 내는 결제에는 기간이 없다.
    func isPaid(on day: CalendarDay) -> Bool {
        let next = cycle.firstIndex(from: firstChargeDay, reaching: day)
        guard next > 0, let renewal = cycle.day(next, from: firstChargeDay), renewal > day,
            let last = cycle.day(next - 1, from: firstChargeDay)
        else { return false }
        return last <= lastPossibleDay ?? last
    }

    public func monthlyEquivalent(on day: CalendarDay) -> Money {
        let price = prices.price(on: day)
        let share = price.amount * cycle.chargesPerMonth / Decimal(max(people, 1))
        return Money(rounding: share, price.currency) ?? .zero(price.currency)
    }
}

extension BillingCycle {
    // 직전 결제일이 아니라 첫 결제일에서 매번 다시 센다. 그래야 31일 결제가 2월 말일을 지나 3월에
    // 31일로 돌아온다.
    func day(_ index: Int, from anchor: CalendarDay) -> CalendarDay? {
        switch self {
        case .once: index == 0 ? anchor : nil
        case .every(let count, .day): anchor.adding(days: index * count)
        case .every(let count, .week): anchor.adding(days: index * count * 7)
        case .every(let count, .month):
            anchor.yearMonth.adding(months: index * count).day(anchor.day)
        case .every(let count, .year):
            anchor.yearMonth.adding(months: index * count * 12).day(anchor.day)
        }
    }

    /// `target` 이후의 첫 결제 순번.
    func firstIndex(from anchor: CalendarDay, reaching target: CalendarDay) -> Int {
        guard target > anchor else { return 0 }
        let estimate =
            switch self {
            case .once: 1
            case .every(let count, .day): anchor.days(until: target) / count
            case .every(let count, .week): anchor.days(until: target) / (count * 7)
            case .every(let count, .month): anchor.yearMonth.months(until: target.yearMonth) / count
            case .every(let count, .year):
                anchor.yearMonth.months(until: target.yearMonth) / (count * 12)
            }
        guard let day = day(estimate, from: anchor), day < target else { return estimate }
        return estimate + 1
    }
}
