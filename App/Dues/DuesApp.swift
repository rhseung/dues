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
