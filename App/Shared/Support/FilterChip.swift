import SwiftUI

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            Text(title)
                .font(.chip)
                .fixedSize()
                .foregroundStyle(
                    isSelected ? PlatformColor.accent.readableForeground : .secondary
                )
                .padding(.horizontal, Metrics.chipPadding)
                .frame(minWidth: 30)
                .frame(height: Metrics.chipHeight)
                .background(isSelected ? Color.accentColor : Color.group, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
