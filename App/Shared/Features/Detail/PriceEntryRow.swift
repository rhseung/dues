import Charts
import DuesFeatures
import SwiftUI

struct PriceEntryRow: View {
    @Environment(AppModel.self) private var model
    let entry: PriceEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.text(entry.price)).fontWeight(.semibold).fontDesign(.rounded)
                Text("\(entry.day.longText)부터").font(.panelCaption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(difference).font(.panelNote.weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
        }
    }

    private var difference: String {
        guard entry.previous != nil else { return "시작" }
        guard let change = entry.difference else { return "통화 변경" }
        return (change.minorUnits > 0 ? "+" : "") + model.text(change)
    }
}
