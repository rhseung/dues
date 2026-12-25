import SwiftUI

struct EditorChrome<Fields: View>: View {
    let title: String
    let saveLabel: String
    let tint: Color
    let problem: String?
    let canSave: Bool
    let cancel: () -> Void
    let delete: (() -> Void)?
    let save: () -> Void
    @ViewBuilder let fields: Fields

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: title, subtitle: problem, isWarning: true) {
                Button("취소", action: cancel).buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } trailing: {
                HStack(spacing: 8) {
                    if let delete {
                        CircleButton(label: "구독 삭제", symbol: "trash", action: delete)
                    }
                    Button(saveLabel, action: save)
                        .buttonStyle(PillButtonStyle(isProminent: true))
                        .disabled(!canSave)
                }
            }
            ScrollView {
                VStack(spacing: Spacing.between) { fields }
                    .padding(.horizontal, Spacing.edge)
                    .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .fadingScroll()
        }
        .background { Glow(color: tint) }
    }
}
