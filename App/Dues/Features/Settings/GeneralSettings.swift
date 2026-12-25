import DuesData
import ServiceManagement
import SwiftUI

struct GeneralSettings: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
    @State private var isRefreshing = false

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
            Section("통화") {
                LabeledContent {
                    CurrencyPicker(currency: baseCurrency)
                } label: {
                    Text("기본 통화")
                    Text("월 합계와 통계에 쓰는 통화예요.")
                }
                LabeledContent("자주 쓰는 통화") { favorites }
                Toggle("소수점 없이 표시", isOn: $settings.hidesDecimals)
                Toggle(isOn: $settings.abbreviates) {
                    Text("큰 금액 축약")
                    Text("예: \(example)")
                }
            }
            Section {
                LabeledContent("마지막 업데이트") {
                    if let date = model.rates?.fetchedAt {
                        Text(date, format: .dateTime.month().day().hour().minute())
                    } else {
                        Text("아직 받지 못했어요")
                    }
                }
                LabeledContent("환율 새로고침") {
                    Button(isRefreshing ? "받는 중…" : "지금 업데이트") {
                        isRefreshing = true
                        Task {
                            await model.refreshRates(force: true)
                            isRefreshing = false
                        }
                    }
                    .disabled(isRefreshing)
                }
            } header: {
                Text("환율")
            } footer: {
                Text("환율은 하루 한 번 자동으로 받아 와요. 실제 결제 금액과 조금 다를 수 있어요.")
            }
        }
    }

    private var example: String {
        Money(12_000, .krw).map(model.compactText) ?? ""
    }

    private var baseCurrency: Binding<CurrencyCode> {
        Binding(
            get: { model.library.preferences.baseCurrency },
            set: { code in edit { $0.baseCurrency = code } })
    }

    private var favorites: some View {
        let selected = model.library.preferences.favoriteCurrencies
        return Menu(selected.isEmpty ? "없음" : selected.map(\.rawValue).joined(separator: ", ")) {
            ForEach(CurrencyCode.common, id: \.self) { code in
                Toggle(
                    code.menuLabel,
                    isOn: Binding(
                        get: { selected.contains(code) },
                        set: { isOn in
                            edit {
                                $0.favoriteCurrencies.removeAll { $0 == code }
                                if isOn { $0.favoriteCurrencies.append(code) }
                            }
                        }))
            }
            // 폼의 스위치 모양이 메뉴 항목까지 내려오면 체크 표시가 사라진다.
            .toggleStyle(.automatic)
        }
        .fixedSize()
    }

    private func edit(_ change: (inout Preferences) -> Void) {
        var preferences = model.library.preferences
        change(&preferences)
        model.perform { try $0.save(preferences) }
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
