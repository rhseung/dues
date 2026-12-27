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
            "\(subscription.name) 구독을 지울까요?", isPresented: $isPresented
        ) {
            Button("영구 삭제", role: .destructive) {
                if model.perform({ try $0.delete(subscription.id) }) != nil { sheet = nil }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("지출 기록도 함께 사라지고 되돌릴 수 없어요. 기록을 남기려면 보관하세요.")
        }
    }
}
