import Charts
import DuesCore
import SwiftUI

struct PriceEntryRow: View {
    @Environment(AppModel.self) private var model
    let entry: PriceEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.text(entry.price)).fontWeight(.semibold).fontDesign(.rounded)
                Text(.pricesSince(entry.day.longText)).font(.panelCaption).foregroundStyle(
                    .secondary)
            }
            Spacer()
            Text(difference).font(.panelNote.weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
        }
    }

    private var difference: String {
        guard entry.previous != nil else { return String(localized: .pricesInitial) }
        guard let change = entry.difference else {
            return String(localized: .pricesCurrencyChanged)
        }
        return (change.minorUnits > 0 ? "+" : "") + model.text(change)
    }
}
