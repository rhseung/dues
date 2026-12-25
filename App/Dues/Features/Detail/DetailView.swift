import DuesData
import SwiftUI

struct DetailView: View {
    @Environment(\.openURL) private var openURL
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                DetailBody(subscription: subscription, sheet: $sheet).padding(.bottom, 12)
            }
            .fadingScroll()
            footer
        }
        .font(.system(size: 13))
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .frame(width: 441, height: 567)
        .background { DetailBackground(subscription: subscription) }
    }

    private var header: some View {
        HStack {
            StatusMenu(subscription: subscription, sheet: $sheet) { phase in
                Label(phase.label, systemImage: "circle.fill")
                    .foregroundStyle(phase.color, .primary)
            }
            .buttonStyle(.borderless)
            Spacer()
            Button("닫기", systemImage: "xmark") { sheet = nil }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .keyboardShortcut(.cancelAction)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            if let url = subscription.cancelURL {
                Button("해지 페이지", systemImage: "arrow.up.right") { openURL(url) }
            }
            Button("편집", systemImage: "pencil") { sheet = .edit(subscription.id) }
        }
        .buttonStyle(.glass)
        .controlSize(.large)
    }
}
