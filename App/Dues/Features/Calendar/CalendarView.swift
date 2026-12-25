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
        let byDay = Dictionary(grouping: charges, by: \.day)
        return VStack(spacing: 0) {
            MonthHeader(
                month: $month, total: calculator.total(of: charges),
                largest: calculator.largest(of: charges))
            Spacer(minLength: 8)
            weekdays
            grid(byDay, extraHeight).padding(.bottom, 14)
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

    private var weekdays: some View {
        HStack(spacing: 4) {
            ForEach(CalendarDay.weekdays, id: \.self) { name in
                Text(name).frame(maxWidth: .infinity)
            }
        }
        .font(.system(size: 10.5, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.bottom, 8)
        .accessibilityHidden(true)
    }

    private func grid(_ charges: [CalendarDay: [Charge]], _ extraHeight: CGFloat) -> some View {
        let leading = month.firstDay.weekdayFromMonday
        let weeks = (leading + month.dayCount + 6) / 7
        let first = month.firstDay.adding(days: -leading)
        return Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            ForEach(0..<weeks, id: \.self) { week in
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        cell(first.adding(days: week * 7 + column), charges)
                    }
                }
                .frame(height: (weeks > 5 ? 34 : 42) + extraHeight / CGFloat(weeks))
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: CalendarDay, _ charges: [CalendarDay: [Charge]]) -> some View {
        if day.yearMonth == month {
            let items = (charges[day] ?? []).compactMap {
                model.library.subscription($0.subscriptionID)
            }
            DayCell(day: day, subscriptions: items, isToday: day == model.today) { openDay = day }
                .popover(isPresented: isOpen(day), arrowEdge: .bottom) {
                    DayPopover(day: day, charges: charges[day] ?? [], sheet: $sheet) {
                        openDay = nil
                    }
                }
        } else {
            RoundedRectangle(cornerRadius: DayCell.radius).fill(Color.cell.opacity(0.45))
                .accessibilityHidden(true)
        }
    }

    private func isOpen(_ day: CalendarDay) -> Binding<Bool> {
        Binding(get: { openDay == day }, set: { if !$0, openDay == day { openDay = nil } })
    }

    private func move(_ months: Int) -> KeyPress.Result {
        month = month.adding(months: months)
        return .handled
    }
}
