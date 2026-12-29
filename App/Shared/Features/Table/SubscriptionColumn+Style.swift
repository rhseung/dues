import DuesFeatures
import SwiftUI

extension SubscriptionColumn {
    static let spacing: CGFloat = 16

    var title: LocalizedStringResource {
        switch self {
        case .name: .fieldName
        case .amount: .fieldAmount
        case .cycle: .tableColumnCycle
        case .next: .fieldNextPayment
        case .category: .fieldCategory
        case .phase: .fieldStatus
        }
    }

    var alignment: Alignment { self == .amount ? .trailing : .leading }
}
