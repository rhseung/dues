import DuesData
import SwiftUI

struct CalendarView: View {
    @Environment(AppModel.self) private var model
    @Binding var month: YearMonth
    @Binding var sheet: Sheet?
    @State private var openDay: CalendarDay?
    @FocusState private var isFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            content(extraHeight: max(0, proxy.size.height - MainWindow.baseHeight))
        }
    }

    private func content(extraHeight: CGFloat) -> some View {
        let calculator = model.calculator
        let charges = calculator.charges(in: month.days)
        let total = calculator.total(of: charges)
        // 환율 안내가 합계 아래에 나오면 그만큼 칸을 낮춰야 가장 작은 창에서 넘치지 않는다.
        let hasNotice = !total.missingRates.isEmpty
        return VStack(spacing: 0) {
            MonthHeader(month: $month, total: total)
            Spacer(minLength: 8)
            MonthGrid(
                month: month, charges: charges, style: .window,
                rowHeight: { weeks in
                    let base: CGFloat = weeks > 5 ? (hasNotice ? 34 : 37) : (hasNotice ? 42 : 46)
                    return base + extraHeight / CGFloat(weeks)
                }, openDay: $openDay,
                popover: { day, charges in
                    DayPopover(day: day, charges: charges, sheet: $sheet) { openDay = nil }
                }
            )
            .padding(.bottom, 14)
            Button("구독 추가", systemImage: "plus") { sheet = .presets(startDay: nil) }
                .buttonStyle(.glass)
                .controlSize(.large)
                .padding(.bottom, 14)
        }
        .padding(.top, 4)
        .padding(.horizontal, 30)
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onAppear { isFocused = true }
        .onKeyPress(.leftArrow) { move(-1) }
        .onKeyPress(.rightArrow) { move(1) }
        .onKeyPress(characters: CharacterSet(charactersIn: "tTㅅ")) { _ in
            month = model.today.yearMonth
            return .handled
        }
    }

    private func move(_ months: Int) -> KeyPress.Result {
        month = month.adding(months: months)
        return .handled
    }
}

extension CalendarStyle {
    fileprivate static let window = CalendarStyle(
        spacing: 4, radius: 12, weekdaySize: 10.5, numberSize: 10.5, numberInset: 5
    ) { cell, count in
        fitted(max(26, min(cell.width, cell.height) * 0.55), count: count, in: cell.width - 28)
    }
}
