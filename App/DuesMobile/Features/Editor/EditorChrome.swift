import SwiftUI

struct EditorChrome<Fields: View>: View {
    let title: String
    let saveLabel: String
    let problem: String?
    let canSave: Bool
    let cancel: () -> Void
    let save: () -> Void
    @ViewBuilder let fields: Fields

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: title, subtitle: problem, isWarning: true) {
                Button("취소", action: cancel).buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } trailing: {
                Button(saveLabel, action: save).buttonStyle(PillButtonStyle(isProminent: true))
                    .disabled(!canSave)
            }
            ScrollView {
                VStack(spacing: 10) { fields }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .fadingScroll()
        }
    }
}
