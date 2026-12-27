import DuesData
import SwiftUI

struct DuesCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel?

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            item("구독 추가…", "n") { $0.sheet = .presets(startDay: nil) }
        }
        CommandGroup(before: .toolbar) {
            item("캘린더", "1") { $0.mode = .calendar }
            item("표", "2") { $0.mode = .table }
            item("통계", "3") { $0.mode = .stats }
            Divider()
        }
        CommandGroup(after: .textEditing) {
            item("구독 찾기", "f") {
                $0.mode = .table
                $0.isSearching = true
            }
        }
    }

    private func item(
        _ label: String, _ key: KeyEquivalent, _ action: @escaping (Navigation) -> Void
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
