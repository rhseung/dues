import DuesCore
import SwiftUI

struct RatesSection: View {
    @Environment(AppModel.self) private var model
    @State private var isRefreshing = false

    var body: some View {
        Section {
            LabeledContent(.ratesLastUpdate) {
                if let date = model.rates?.fetchedAt {
                    Text(date, format: .dateTime.month().day().hour().minute())
                } else {
                    Text(.commonNever)
                }
            }
            LabeledContent(.ratesRefresh) {
                Button(isRefreshing ? .ratesUpdating : .ratesUpdateNow) {
                    isRefreshing = true
                    Task {
                        await model.refreshRates(force: true)
                        isRefreshing = false
                    }
                }
                .disabled(isRefreshing)
            }
        } header: {
            Text(.ratesTitle)
        } footer: {
            Text(.ratesNote)
        }
    }
}
