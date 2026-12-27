import SwiftUI

struct CircleButton: View {
    let label: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(CircleButtonStyle())
    }

    static func close(_ action: @escaping () -> Void) -> some View {
        CircleButton(label: "닫기", symbol: "xmark", action: action)
            .keyboardShortcut(.cancelAction)
    }
}
