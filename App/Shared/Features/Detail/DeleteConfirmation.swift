import DuesCore
import SwiftUI

extension View {
    func confirmsDeletion(
        of subscription: Subscription, isPresented: Binding<Bool>, sheet: Binding<Sheet?>
    ) -> some View {
        modifier(
            DeleteConfirmation(subscription: subscription, isPresented: isPresented, sheet: sheet))
    }
}

private struct DeleteConfirmation: ViewModifier {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var isPresented: Bool
    @Binding var sheet: Sheet?

    func body(content: Content) -> some View {
        content.alert(
            .subscriptionsDeleteTitle(subscription.name), isPresented: $isPresented
        ) {
            Button(.subscriptionsDeleteConfirm, role: .destructive) {
                if model.perform({ try $0.delete(subscription.id) }) != nil { sheet = nil }
            }
            Button(.commonCancel, role: .cancel) {}
        } message: {
            Text(.subscriptionsDeleteNoteWithArchive)
        }
    }
}
