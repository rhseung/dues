import ServiceManagement
import SwiftUI

struct GeneralSettings: View {
    @Environment(LocalSettings.self) private var settings
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Toggle("로그인 시 실행", isOn: $launchesAtLogin)
                    .onChange(of: launchesAtLogin) { updateLoginItem() }
                Toggle(isOn: $settings.menuBarOnly) {
                    Text("메뉴 막대에만 표시")
                    Text("메인 창과 Dock 아이콘 없이 메뉴 막대에서만 실행해요.")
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
                title: "로그인 항목을 바꾸지 못했어요", message: error.localizedDescription
            ).show()
        }
    }
}
