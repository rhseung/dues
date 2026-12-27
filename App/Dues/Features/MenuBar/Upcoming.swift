import DuesData
import SwiftUI

struct Upcoming: Identifiable {
    let charge: Charge
    let subscription: Subscription
    var id: String { "\(charge.subscriptionID)\(charge.day.iso)" }
    var endsTrial: Bool { charge.day == subscription.trialEndDay }
}

extension AppModel {
    /// 메뉴 막대는 메인 창에서 고른 목록과 상관없이 모든 구독을 보여 준다.
    func upcoming(_ count: Int) -> [Upcoming] {
        let days = today...today.adding(days: 366)
        return calculator(for: library.subscriptions).charges(in: days).lazy.compactMap { charge in
            self.library.subscription(charge.subscriptionID).map {
                Upcoming(charge: charge, subscription: $0)
            }
        }
        .prefix(count).map(\.self)
    }
}
