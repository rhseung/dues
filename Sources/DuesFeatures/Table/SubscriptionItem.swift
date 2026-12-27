import DuesCore
import Foundation

/// 표의 한 줄.
public struct SubscriptionItem: Identifiable {
    public let subscription: Subscription
    /// 내 몫.
    public let price: Money
    /// 결제가 더 없으면 `nil`.
    public let next: CalendarDay?
    public let category: String
    public let categoryColorHex: String
    public let phase: Subscription.Phase
    public let cycle: String

    let phaseLabel: String
    /// 기본 통화로 바꾼 금액. 환율이 없으면 0이다.
    let comparableAmount: Int64

    public var id: UUID { subscription.id }
    public var name: String { subscription.name }

    func precedes(_ other: Self, by column: SubscriptionColumn) -> Bool {
        switch column {
        case .name: name.localizedStandardCompare(other.name) == .orderedAscending
        case .amount: comparableAmount < other.comparableAmount
        case .cycle: cycle < other.cycle
        // 결제가 더 없는 구독은 맨 뒤로 보낸다.
        case .next: (next?.iso ?? "9999") < (other.next?.iso ?? "9999")
        case .category: category < other.category
        case .phase: phaseLabel < other.phaseLabel
        }
    }

    func matches(_ query: String) -> Bool {
        query.isEmpty
            || [name, category, subscription.notes].contains {
                $0.localizedStandardContains(query)
            }
    }
}
