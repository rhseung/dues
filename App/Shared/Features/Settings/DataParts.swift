import DuesData
import SwiftUI

struct SyncStatus: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if Launch.shared.isSyncing {
            LabeledContent("마지막 동기화") {
                if let event = model.lastSync {
                    Text(event.finishedAt, format: .dateTime.month().day().hour().minute())
                } else {
                    Text("아직 없어요")
                }
            }
            if let failure = model.lastSync?.failure {
                Label(failure, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Color.increase)
            }
        }
    }
}

extension View {
    func dataDialogs(isErasing: Binding<Bool>, restoring: Binding<Library?>) -> some View {
        modifier(DataDialogs(isErasing: isErasing, restoring: restoring))
    }
}

private struct DataDialogs: ViewModifier {
    @Environment(AppModel.self) private var model
    @Binding var isErasing: Bool
    @Binding var restoring: Library?

    func body(content: Content) -> some View {
        content
            .confirmationDialog("모든 데이터를 지울까요?", isPresented: $isErasing) {
                Button("모두 지우기", role: .destructive) {
                    model.perform { try $0.eraseEverything() }
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("되돌릴 수 없어요. iCloud 동기화를 켰다면 다른 기기에서도 지워져요.")
            }
            .confirmationDialog(
                "백업에서 구독 \(restoring?.subscriptions.count ?? 0)개를 되돌릴까요?",
                isPresented: Binding(get: { restoring != nil }, set: { if !$0 { restoring = nil } })
            ) {
                Button("되돌리기") {
                    if let restoring { model.perform { try $0.restore(restoring) } }
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("백업에 있는 구독은 백업의 값으로 바뀌고, 백업에 없는 구독은 그대로 남아요.")
            }
    }
}
