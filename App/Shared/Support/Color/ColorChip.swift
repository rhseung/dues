import SwiftUI

struct ColorChip: View {
    let name: LocalizedStringResource
    let hex: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle().fill(Color(hex: hex))
                .overlay { Circle().strokeBorder(.primary.opacity(0.18)) }
                .padding(isSelected ? 4 : 1)
                .overlay {
                    if isSelected { Circle().strokeBorder(Color(hex: hex), lineWidth: 2) }
                }
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: Metrics.swatch)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
