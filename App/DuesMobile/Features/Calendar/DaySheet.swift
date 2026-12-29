import DuesCore
import SwiftUI

struct DaySheet: View {
    @Environment(AppModel.self) private var model
    let day: CalendarDay
    @Binding var sheet: Sheet?

    var body: some View {
        let charges = model.calendar.charges(on: day)
        VStack(spacing: 0) {
            SheetBar(
                title: Text(day.title), subtitle: Text(.commonSubscriptionCount(charges.count))
            ) {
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
