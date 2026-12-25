import DuesData
import SwiftUI

struct DetailView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.isWide) private var isWide
    let subscription: Subscription
    @Binding var sheet: Sheet?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                DetailBody(subscription: subscription, sheet: $sheet)
                if let url = subscription.cancelURL {
                    Button("해지 페이지", systemImage: "arrow.up.right") { openURL(url) }
                        .buttonStyle(PillButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 42)
            .padding(.bottom, 16)
            .measuresSheet()
        }
        .fadingScroll(.bottom)
        .overlay(alignment: .top) { header }
        .background { DetailBackground(subscription: subscription).ignoresSafeArea() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            StatusMenu(subscription: subscription, sheet: $sheet) { phase in
                HStack(spacing: 7) {
                    Circle().fill(phase.color).frame(width: 9, height: 9)
                    Text(phase.label)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .bold))
                }
            }
            .buttonStyle(PillButtonStyle())
            Spacer()
            Button("편집") { sheet = .edit(subscription.id) }.buttonStyle(PillButtonStyle())
            if isWide { CircleButton.close { sheet = nil } }
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }
}
