import DuesCore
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
