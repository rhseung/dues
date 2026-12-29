import DuesCore
import DuesFeatures
import Foundation

extension SubscriptionTableModel {
    var emptyText: LocalizedStringResource {
        guard query.isEmpty else { return .tableEmptySearch(query) }
        return kind.map { .tableEmptyKind(String(localized: $0.label)) } ?? .tableEmpty
    }
}

extension SubscriptionTableModel.Labels {
    static let shown = Self(
        cycle: { String(localized: $0.label) }, phase: { String(localized: $0.label) },
        category: { $0.map { DefaultNames.shown($0.name) } ?? String(localized: .commonNone) })
}
