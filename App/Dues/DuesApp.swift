import DuesData
import SwiftUI

@main
struct DuesApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Dues", id: "main") {
            LaunchedView { MainView() }
                .containerBackground(Color(light: "FFFFFF", dark: "2B2B2D"), for: .window)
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
        Launch.shared.model?.start()
    }

    // 창을 닫아도 메뉴 막대와 알림은 계속 돌아야 한다.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

/// 저장소를 열지 못해도 앱은 떠서 이유를 보여 준다.
struct Launch {
    static let shared = Launch()

    let model: AppModel?
    let failure: String?
    /// iCloud 없이 빌드한 앱이면 `nil`.
    let cloudContainer: String?
    let isSyncing: Bool

    var startsHidden: Bool {
        guard let settings = model?.settings else { return false }
        return settings.menuBarOnly && settings.hasOnboarded
    }

    private init() {
        let settings = LocalSettings()
        let container = Bundle.main.object(forInfoDictionaryKey: "DuesICloudContainer")
        cloudContainer = (container as? String).flatMap { $0.isEmpty ? nil : $0 }
        isSyncing = settings.syncsWithICloud && cloudContainer != nil
        do {
            let store = try DuesStore(cloudContainer: isSyncing ? cloudContainer : nil)
            model = AppModel(store: store, settings: settings)
            failure = nil
        } catch {
            model = nil
            failure = error.localizedDescription
        }
    }
}

struct LaunchedView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        if let model = Launch.shared.model {
            content.environment(model).environment(model.settings)
        } else {
            ContentUnavailableView(
                "데이터를 열 수 없어요", systemImage: "externaldrive.badge.exclamationmark",
                description: Text(Launch.shared.failure ?? "")
            )
            .frame(width: 420, height: 260)
        }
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
