import SwiftUI

struct DuesCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel?

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            item(.subscriptionsAddMenu, "n") { $0.sheet = .presets(startDay: nil) }
        }
        CommandGroup(before: .toolbar) {
            item(.calendarTitle, "1") { $0.mode = .calendar }
            item(.tableTitle, "2") { $0.mode = .table }
            item(.statsTitle, "3") { $0.mode = .stats }
            Divider()
        }
        CommandGroup(after: .textEditing) {
            item(.subscriptionsFind, "f") {
                $0.mode = .table
                $0.isSearching = true
            }
        }
    }

    private func item(
        _ label: LocalizedStringResource, _ key: KeyEquivalent,
        _ action: @escaping (Navigation) -> Void
    ) -> some View {
        Button(label) {
            guard let model else { return }
            openWindow(id: "main")
            action(model.navigation)
        }
        .keyboardShortcut(key)
        .disabled(model?.settings.hasOnboarded != true)
    }
}
