import DuesCore
import SwiftUI

struct CurrencyPicker: View {
    @Environment(AppModel.self) private var model
    @Binding var currency: CurrencyCode

    var body: some View {
        let preferences = model.library.preferences
        let favorites = [preferences.baseCurrency] + preferences.favoriteCurrencies
        let top = Set(favorites + [currency]).sorted()
        // Picker는 가장 긴 항목만큼 넓어져서 코드만 보이는 Menu를 쓴다.
        Menu {
            Picker(.currencyTitle, selection: $currency) {
                ForEach(top, id: \.self) { Text($0.menuLabel).tag($0) }
                Divider()
                ForEach(CurrencyCode.common.filter { !top.contains($0) }, id: \.self) {
                    Text($0.menuLabel).tag($0)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 4) {
                Text(currency.rawValue)
                // Mac의 Menu는 화살표를 스스로 붙인다.
                if Metrics.splitsWideRows {
                    Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                }
            }
        }
        .tint(.primary)
        .fixedSize()
        .accessibilityLabel(.currencyLabel(currency.rawValue))
    }
}

extension CurrencyCode {
    static let common: [CurrencyCode] = [
        "KRW", "USD", "EUR", "JPY", "GBP", "CNY", "TWD", "HKD", "SGD", "AUD", "CAD", "CHF", "INR",
        "THB", "VND", "IDR", "MYR", "PHP", "NZD", "SEK", "NOK", "DKK", "PLN", "CZK", "TRY", "BRL",
        "MXN", "ZAR", "AED",
    ].compactMap(CurrencyCode.init)

    var menuLabel: String {
        let name = Locale.current.localizedString(forCurrencyCode: rawValue)
        return name.map { "\(rawValue) \($0)" } ?? rawValue
    }
}
