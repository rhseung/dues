import DuesCore
import DuesData
import SwiftUI

struct CurrencySection: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section(.currencyTitle) {
            LabeledContent {
                CurrencyPicker(currency: baseCurrency)
            } label: {
                Text(.currencyBase)
                Text(.currencyBaseNote)
            }
            LabeledContent(.currencyFavorites) { favorites }
            Toggle(.currencyHideDecimals, isOn: $settings.hidesDecimals)
            Toggle(isOn: $settings.abbreviates) {
                Text(.currencyAbbreviate)
                Text(.currencyExample(example))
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
        let title =
            selected.isEmpty
            ? String(localized: .commonNone) : selected.map(\.rawValue).joined(separator: ", ")
        return Menu(title) {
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
}
