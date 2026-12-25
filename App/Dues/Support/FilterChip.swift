import SwiftUI

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .fixedSize()
                .foregroundStyle(
                    isSelected ? NSColor.controlAccentColor.readableForeground : .secondary
                )
                .padding(.horizontal, 7)
                .frame(minWidth: 30)
                .frame(height: 26)
                .background(isSelected ? Color.accentColor : Color.group, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
