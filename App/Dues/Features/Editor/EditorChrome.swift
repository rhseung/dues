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
            ScrollView {
                VStack(spacing: 10) { fields }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
            }
            .fadingScroll()
            HStack {
                Button("취소", action: cancel).keyboardShortcut(.cancelAction)
                Spacer()
                if let problem {
                    Text(problem).font(.system(size: 12)).foregroundStyle(Color.increase)
                }
                Button(saveLabel, action: save)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
            .controlSize(.large)
            .padding(.horizontal, 16)
            .frame(height: 56)
        }
        .font(.system(size: 13))
        .frame(width: 490, height: 573)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}
