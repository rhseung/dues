import DuesCore
import DuesFeatures

extension SubscriptionTableModel {
    var emptyText: String {
        guard query.isEmpty else { return "\"\(query)\" 검색 결과가 없어요" }
        return kind.map { "\($0.label)에 해당하는 구독이 없어요" } ?? "구독이 없어요"
    }
}

extension SubscriptionTableModel.Labels {
    static let shown = Self(cycle: \.label, phase: \.label, noCategory: "없음")
}
