import DuesData
import SwiftUI

struct SyncStatus: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if Launch.shared.isSyncing {
            LabeledContent(.dataLastSync) {
                if let event = model.lastSync {
                    Text(event.finishedAt, format: .dateTime.month().day().hour().minute())
                } else {
                    Text(.commonNever)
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
            .confirmationDialog(.dataEraseTitle, isPresented: $isErasing) {
                Button(.dataEraseConfirm, role: .destructive) {
                    model.perform { try $0.eraseEverything() }
                }
                Button(.commonCancel, role: .cancel) {}
            } message: {
                Text(.dataEraseMessage)
            }
            .confirmationDialog(
                .dataRestoreTitle(restoring?.subscriptions.count ?? 0),
                isPresented: Binding(get: { restoring != nil }, set: { if !$0 { restoring = nil } })
            ) {
                Button(.dataRestoreConfirm) {
                    if let restoring { model.perform { try $0.restore(restoring) } }
                }
                Button(.commonCancel, role: .cancel) {}
            } message: {
                Text(.dataRestoreMessage)
            }
    }
}
