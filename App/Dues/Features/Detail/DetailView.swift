import DuesData
import SwiftUI

struct DetailView: View {
    @Environment(\.openURL) private var openURL
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        ScrollView {
            DetailBody(subscription: subscription, sheet: $sheet)
                .padding(.horizontal, Spacing.edge)
                .padding(.top, 36)
                .padding(.bottom, Spacing.edge)
        }
        .fadingScroll(.bottom)
        .overlay(alignment: .top) { header }
        .font(.panel)
        .frame(width: 420)
        // 내용만큼만 커지고, 메모가 길면 안에서 스크롤한다.
        .frame(maxHeight: 620)
        .fixedSize(horizontal: false, vertical: true)
        .background { Glow(color: subscription.accent) }
    }

    private var header: some View {
        HStack(spacing: 8) {
            StatusMenu(subscription: subscription)
            Spacer()
            if let url = subscription.cancelURL {
                Button("해지 페이지", systemImage: "arrow.up.right") { openURL(url) }
                    .buttonStyle(PillButtonStyle())
            }
            Button("편집") { sheet = .edit(subscription.id) }.buttonStyle(PillButtonStyle())
            CircleButton.close { sheet = nil }
        }
        .padding(Spacing.edge)
    }
}
