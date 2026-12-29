import DuesCore
import SwiftUI

struct DetailView: View {
    @Environment(\.isWide) private var isWide
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        ScrollView {
            DetailBody(subscription: subscription, sheet: $sheet)
                .padding(.horizontal, 16)
                .padding(.top, 42)
                .padding(.bottom, 16)
                .measuresSheet()
        }
        .fadingScroll(.bottom)
        .overlay(alignment: .top) { header }
        .background { Glow(color: subscription.accent) }
    }

    private var header: some View {
        HStack(spacing: 8) {
            StatusMenu(subscription: subscription)
            Spacer()
            Button(.commonEdit) { sheet = .edit(subscription.id) }.buttonStyle(PillButtonStyle())
            if isWide { CircleButton.close { sheet = nil } }
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }
}
