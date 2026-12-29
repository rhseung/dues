import DuesCore
import SwiftUI

struct DayPopover: View {
    let day: CalendarDay
    let charges: [Charge]
    let open: (Sheet) -> Void

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 1) {
                Text(day.title).font(.barTitle)
                Text(.commonSubscriptionCount(charges.count)).font(.panelNote).foregroundStyle(
                    .secondary)
            }
            if charges.count > 5 {
                ScrollView { rows }.fadingScroll().frame(height: 340)
            } else {
                rows
            }
            if !charges.isEmpty { DayTotal(charges: charges) }
        }
        .font(.panel)
        .padding(16)
        .frame(width: 344)
    }

    private var rows: some View { DayCharges(day: day, charges: charges, open: open) }
}
