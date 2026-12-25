import DuesData
import SwiftUI

struct DayPopover: View {
    let day: CalendarDay
    let charges: [Charge]
    @Binding var sheet: Sheet?
    let close: () -> Void

    var body: some View {
        VStack(spacing: Spacing.between) {
            VStack(spacing: 2) {
                Text("구독").font(.system(size: 16, weight: .bold))
                Text(day.longText).font(.system(size: 12)).foregroundStyle(.secondary)
            }
            if charges.count > 4 {
                ScrollView { rows }.fadingScroll().frame(height: 262)
            } else {
                rows
            }
            if !charges.isEmpty { DayTotal(charges: charges) }
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 308)
    }

    private var rows: some View { DayCharges(day: day, charges: charges, open: open) }

    private func open(_ next: Sheet) {
        close()
        sheet = next
    }
}
