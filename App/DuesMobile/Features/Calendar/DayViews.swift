import DuesData
import SwiftUI

struct DaySheet: View {
    @Environment(AppModel.self) private var model
    let day: CalendarDay
    @Binding var sheet: Sheet?

    var body: some View {
        let charges = model.calculator.charges(in: day...day)
        VStack(spacing: 0) {
            SheetBar(title: day.title, subtitle: "구독 \(charges.count)개") {
                EmptyView()
            } trailing: {
                EmptyView()
            }
            ScrollView {
                VStack(spacing: 10) {
                    DayCharges(day: day, charges: charges) { sheet = $0 }
                    if !charges.isEmpty { DayTotal(charges: charges) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .measuresSheet(adding: SheetBarMetrics.height)
            }
            .fadingScroll()
        }
    }
}

struct DayPopover: View {
    let day: CalendarDay
    let charges: [Charge]
    let open: (Sheet) -> Void

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 1) {
                Text(day.title).font(.barTitle)
                Text("구독 \(charges.count)개").font(.panelNote).foregroundStyle(.secondary)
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
