import DuesData
import SwiftUI

struct KindChips: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.chipSpacing) {
                chip("전체", nil)
                ForEach(SubscriptionKind.allCases, id: \.self) { chip($0.label, $0) }
            }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollClipDisabled()
    }

    private func chip(_ title: String, _ kind: SubscriptionKind?) -> some View {
        FilterChip(title: title, isSelected: model.navigation.kind == kind) {
            model.navigation.kind = kind
        }
    }
}
