import SwiftUI

struct ImportReviewChrome<Content: View>: View {
    let title: LocalizedStringResource
    let found: Int
    let chosen: Int
    let cancel: () -> Void
    let add: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: Text(title), subtitle: Text(.importFound(found))) {
                EmptyView()
            } trailing: {
                CircleButton.close(cancel)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    content
                    Text(.importEditLater)
                        .font(.panelNote).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .fadingScroll()
            Button(action: add) { Text(.importAddCount(chosen)).frame(maxWidth: .infinity) }
                .buttonStyle(PillButtonStyle(isProminent: true, height: 52))
                .disabled(chosen == 0)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
    }
}
