import DuesFeatures
import SwiftUI

extension SubscriptionColumn {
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
}
