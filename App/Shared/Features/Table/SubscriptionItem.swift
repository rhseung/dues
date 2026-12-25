import DuesData
import SwiftUI

struct SubscriptionItem: Identifiable {
    let subscription: Subscription
    let price: Money
    let amountSort: Int64
    let next: CalendarDay?
    let category: String
    let categoryColor: String
    let phase: Subscription.Phase
    var id: UUID { subscription.id }
    var name: String { subscription.name }
    var cycle: String { subscription.cycle.label }
}

extension AppModel {
    /// 고른 목록과 종류에 드는 구독. 검색어는 여기서 거르지 않는다.
    var listedSubscriptions: [Subscription] {
        guard let kind = navigation.kind else { return visibleSubscriptions }
        let base = library.preferences.baseCurrency
        return visibleSubscriptions.filter { kind.includes($0, on: today, base: base) }
    }

    var emptyListText: String {
        guard navigation.query.isEmpty else { return "\"\(navigation.query)\" 검색 결과가 없어요" }
        return navigation.kind.map { "\($0.label)에 해당하는 구독이 없어요" } ?? "구독이 없어요"
    }

    func tableRows(
        _ subscriptions: [Subscription], sortedBy column: SubscriptionColumn
    ) -> [SubscriptionItem] {
        let calculator = calculator
        let query = navigation.query
        return subscriptions.map { subscription in
            let price = subscription.share(on: today)
            let category = library.category(subscription.categoryID)
            return SubscriptionItem(
                subscription: subscription, price: price,
                amountSort: calculator.rates.convert(price, to: calculator.currency)?.minorUnits
                    ?? 0,
                next: subscription.nextCharge(from: today)?.day,
                category: category?.name ?? "없음", categoryColor: category?.colorHex ?? "8E8E93",
                phase: subscription.phase(on: today))
        }
        .filter { row in
            query.isEmpty
                || [row.name, row.category, row.subscription.notes].contains {
                    $0.localizedStandardContains(query)
                }
        }
        .sorted(by: column.precedes)
    }
}

enum SubscriptionColumn: CaseIterable {
    case name, amount, cycle, next, category, phase

    static let spacing: CGFloat = 16

    var title: String {
        switch self {
        case .name: "이름"
        case .amount: "금액"
        case .cycle: "주기"
        case .next: "다음 결제"
        case .category: "카테고리"
        case .phase: "상태"
        }
    }

    var alignment: Alignment { self == .amount ? .trailing : .leading }

    func precedes(_ a: SubscriptionItem, _ b: SubscriptionItem) -> Bool {
        switch self {
        case .name: a.name.localizedStandardCompare(b.name) == .orderedAscending
        case .amount: a.amountSort < b.amountSort
        case .cycle: a.cycle < b.cycle
        // 결제가 더 없는 구독은 맨 뒤로 보낸다.
        case .next: (a.next?.iso ?? "9999") < (b.next?.iso ?? "9999")
        case .category: a.category < b.category
        case .phase: a.phase.label < b.phase.label
        }
    }
}
