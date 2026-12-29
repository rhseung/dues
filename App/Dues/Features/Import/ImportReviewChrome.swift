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
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 8) { content }
                    .padding(.horizontal, Spacing.edge)
                    .padding(.bottom, Spacing.edge)
            }
            .fadingScroll()
            footer
        }
        .frame(width: 440, height: 520)
    }

    private var header: some View {
        VStack(spacing: 5) {
            Image(systemName: "square.and.arrow.down")
                .font(.system(size: 18, weight: .semibold)).foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .background(Color.control, in: .rect(cornerRadius: 10))
                .accessibilityHidden(true)
            Text(title).font(.system(size: 16, weight: .bold)).padding(.top, 5)
            Text(.importFoundAndChoose(found))
                .font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .padding(.vertical, Spacing.edge)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Text(.importEditLater)
                .font(.system(size: 11.5)).foregroundStyle(.secondary)
            HStack {
                Button(.commonCancel, action: cancel).keyboardShortcut(.cancelAction)
                Spacer()
                Button(.importAddCount(chosen), action: add)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(chosen == 0)
            }
            .controlSize(.large)
        }
        .padding(Spacing.edge)
    }
}
