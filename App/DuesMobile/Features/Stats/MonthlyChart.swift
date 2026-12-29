import DuesCore
import SwiftUI

struct MonthlyChart: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let size: CGSize
    @State private var picked: Int?

    var body: some View {
        let index = picked ?? spending.initialMonth(today: model.today)
        VStack(spacing: 4) {
            YearRadar(
                spending: spending, size: size,
                selected: Binding(get: { index }, set: { picked = $0 }))
            VStack(spacing: 0) {
                Text(YearMonth.name(ofMonth: index)).font(.panelNote).foregroundStyle(.secondary)
                Text(model.compactText(spending.months[index].total.money)).font(.chartAmount)
            }
            .accessibilityHidden(true)
        }
        .onChange(of: spending.year) { picked = nil }
    }
}
