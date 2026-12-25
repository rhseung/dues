import DuesData
import SwiftUI

extension CalendarDay {
    /// `12월 9일 수요일`
    fileprivate var title: String {
        "\(month)월 \(day)일 \(Self.weekdays[weekdayFromMonday])요일"
    }
}

struct DaySheet: View {
    @Environment(AppModel.self) private var model
    let day: CalendarDay
    @Binding var sheet: Sheet?

    var body: some View {
        let charges = model.calculator.charges(in: day...day)
        VStack(spacing: 0) {
            SheetBar(title: day.title) {
                EmptyView()
            } trailing: {
                CircleButton.close { sheet = nil }
            }
            ScrollView {
                VStack(spacing: 10) {
                    DayCharges(day: day, charges: charges) { sheet = $0 }
                    if !charges.isEmpty { DayTotal(charges: charges) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .fadingScroll()
        }
    }

    static func height(for charges: Int) -> CGFloat {
        let rows = CGFloat(charges + 1) * (Metrics.chargeRow + 1)
        let total = charges > 0 ? Metrics.rowHeight + 10 : 0
        return min(72 + rows + total + 40, 640)
    }
}

struct DayPopover: View {
    let day: CalendarDay
    let charges: [Charge]
    let open: (Sheet) -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text(day.title).font(.body.weight(.bold))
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
        .presentationBackground(Color.sheet)
    }

    private var rows: some View { DayCharges(day: day, charges: charges, open: open) }
}
