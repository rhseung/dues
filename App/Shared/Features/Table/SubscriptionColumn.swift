import DuesData
import SwiftUI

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
