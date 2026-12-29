import DuesCore
import SwiftUI

struct DayTotal: View {
    @Environment(AppModel.self) private var model
    let charges: [Charge]

    var body: some View {
        GroupPanel {
            PanelRow(label: .calendarTotal) {
                Text(model.text(model.calendar.total(of: charges).money))
                    .bold().fontDesign(.rounded)
            }
        }
    }
}
