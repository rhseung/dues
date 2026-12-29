import SwiftUI

struct ColorSwatch: View {
    let label: LocalizedStringResource
    @Binding var hex: String
    @State private var isOpen = false

    var body: some View {
        Button {
            isOpen = true
        } label: {
            Circle().fill(Color(hex: hex))
                .overlay { Circle().strokeBorder(.primary.opacity(0.18)) }
                .frame(width: 18, height: 18)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            ColorPalette(hex: $hex).padding(Spacing.edge)
                .presentationCompactAdaptation(.popover)
        }
    }
}
