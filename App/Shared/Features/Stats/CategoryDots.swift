import DuesCore
import SwiftUI

struct CategoryDots: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let selected: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(spending.categories.enumerated()), id: \.offset) { index, share in
                Circle()
                    .fill(index == selected ? model.stats.color(of: share) : .primary.opacity(0.25))
                    .frame(width: 8, height: 8)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
