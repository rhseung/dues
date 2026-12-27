import SwiftUI

struct GeneralSettings: View {
    var body: some View {
        Form {
            CurrencySection().settingsRows()
            RatesSection().settingsRows()
        }
    }
}
