import SwiftUI

struct CircleButton: View {
    let label: LocalizedStringResource
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(CircleButtonStyle())
    }

    static func close(_ action: @escaping () -> Void) -> some View {
        CircleButton(label: .commonClose, symbol: "xmark", action: action)
            .keyboardShortcut(.cancelAction)
    }
}
