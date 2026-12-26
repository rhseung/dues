import DuesData
import SwiftUI

@main
struct DuesApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Dues", id: "main") {
            LaunchedView { MainView() }
                .containerBackground(Color.window, for: .window)
        }
        .windowResizability(.contentSize)
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultLaunchBehavior(Launch.shared.startsHidden ? .suppressed : .presented)
        .commands { DuesCommands(model: Launch.shared.model) }

        Settings {
            LaunchedView { SettingsView() }
        }

        MenuBarExtra {
            LaunchedView { MenuBarView() }
        } label: {
            MenuBarLabel(model: Launch.shared.model)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        if Launch.shared.startsHidden { NSApp.setActivationPolicy(.accessory) }
        ReminderResponder.shared.start()
        Launch.shared.model?.start()
    }

    // 창을 닫아도 메뉴 막대와 알림은 계속 돌아야 한다.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

extension Launch {
    var startsHidden: Bool {
        guard let settings = model?.settings else { return false }
        return settings.menuBarOnly && settings.hasOnboarded
    }
}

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
