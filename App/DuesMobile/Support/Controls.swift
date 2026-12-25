import SwiftUI

struct SearchField: View {
    let prompt: String
    @Binding var text: String
    var height: CGFloat = 50

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button("지우기", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .padding(.horizontal, height * 0.34)
        .frame(height: height)
        .panelBackground(radius: height / 2)
    }
}
