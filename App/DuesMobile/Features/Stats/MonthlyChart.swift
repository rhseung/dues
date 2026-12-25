import DuesData
import SwiftUI

extension YearlySpending {
    /// 달을 고르기 전에 보여 줄 자리. 올해면 이번 달, 다른 해면 가장 많이 쓴 달이다.
    func initialMonth(today: CalendarDay) -> Int {
        if year == today.year { return today.month - 1 }
        let amounts = months.map(\.total.money.minorUnits)
        return amounts.indices.max { amounts[$0] < amounts[$1] } ?? 0
    }
}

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
                Text("\(index + 1)월").font(.panelNote).foregroundStyle(.secondary)
                Text(model.compactText(spending.months[index].total.money)).font(.chartAmount)
            }
            .accessibilityHidden(true)
        }
        .onChange(of: spending.year) { picked = nil }
    }
}
