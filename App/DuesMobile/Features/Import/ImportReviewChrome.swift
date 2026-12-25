import SwiftUI

struct ImportReviewChrome<Content: View>: View {
    let title: String
    let summary: String
    let chosen: Int
    let cancel: () -> Void
    let add: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: title, subtitle: summary) {
                EmptyView()
            } trailing: {
                CircleButton.close(cancel)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    content
                    Text("가져온 뒤에 결제일과 카테고리를 고칠 수 있어요.")
                        .font(.panelNote).foregroundStyle(.secondary)
                        .padding(.leading, 14)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .fadingScroll()
            Button(action: add) { Text("\(chosen)개 추가").frame(maxWidth: .infinity) }
                .buttonStyle(PillButtonStyle(isProminent: true, height: 52))
                .disabled(chosen == 0)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
    }
}
