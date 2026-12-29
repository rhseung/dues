import DuesCore
import SwiftUI

struct KindChips: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.chipSpacing) {
                chip(.commonAll, nil)
                ForEach(SubscriptionKind.allCases, id: \.self) { chip($0.label, $0) }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollClipDisabled()
    }

    private func chip(_ title: LocalizedStringResource, _ kind: SubscriptionKind?) -> some View {
        FilterChip(title: Text(title), isSelected: model.table.kind == kind) {
            model.table.kind = kind
        }
    }
}
