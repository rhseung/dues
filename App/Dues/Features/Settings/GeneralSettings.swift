import ServiceManagement
import SwiftUI

struct GeneralSettings: View {
    @Environment(LocalSettings.self) private var settings
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Toggle(.generalOpenAtLogin, isOn: $launchesAtLogin)
                    .onChange(of: launchesAtLogin) { updateLoginItem() }
                Toggle(isOn: $settings.menuBarOnly) {
                    Text(.generalMenuBarOnly)
                    Text(.generalMenuBarOnlyNote)
                }
                .onChange(of: settings.menuBarOnly) { settings.applyActivationPolicy() }
            }
            CurrencySection()
            RatesSection()
            CommandLineSection()
        }
    }

    private func updateLoginItem() {
        let service = SMAppService.mainApp
        guard launchesAtLogin != (service.status == .enabled) else { return }
        do {
            if launchesAtLogin { try service.register() } else { try service.unregister() }
        } catch {
            launchesAtLogin = service.status == .enabled
            AppAlert(
                title: .alertLoginItemTitle, detail: error.localizedDescription
            ).show()
        }
    }
}
