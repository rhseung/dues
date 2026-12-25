import DuesData
import SwiftUI

struct CalendarStyle {
    let spacing: CGFloat
    let radius: CGFloat
    let weekdaySize: CGFloat
    let numberSize: CGFloat
    let numberInset: CGFloat
    /// 칸의 크기와 나란히 놓을 로고 수로 정한 로고 하나의 크기.
    let iconSize: (CGSize, Int) -> CGFloat

    /// 로고를 겹쳐 놓아도 칸을 넘지 않는 크기.
    static func fitted(_ size: CGFloat, count: Int, in width: CGFloat) -> CGFloat {
        min(size, width / (1 + 0.625 * CGFloat(max(count, 1) - 1)))
    }
}

/// 요일 줄과 한 달의 날짜 칸. 누른 날의 내용을 칸에 붙여 보여 준다.
struct MonthGrid<Popover: View>: View {
    @Environment(AppModel.self) private var model
    let month: YearMonth
    let charges: [Charge]
    let style: CalendarStyle
    /// 주 수를 받아 칸 하나의 높이를 준다.
    let rowHeight: (Int) -> CGFloat
    @Binding var openDay: CalendarDay?
    @ViewBuilder let popover: (CalendarDay, [Charge]) -> Popover

    var body: some View {
        let byDay = Dictionary(grouping: charges, by: \.day)
        VStack(spacing: 8) {
            weekdays
            grid(byDay)
        }
    }

    private var weekdays: some View {
        HStack(spacing: style.spacing) {
            ForEach(CalendarDay.weekdays, id: \.self) { name in
                Text(name).frame(maxWidth: .infinity)
            }
        }
        .font(.system(size: style.weekdaySize, weight: .semibold))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    private func grid(_ charges: [CalendarDay: [Charge]]) -> some View {
        let leading = month.firstDay.weekdayFromMonday
        let weeks = (leading + month.dayCount + 6) / 7
        let first = month.firstDay.adding(days: -leading)
        return Grid(horizontalSpacing: style.spacing, verticalSpacing: style.spacing) {
            ForEach(0..<weeks, id: \.self) { week in
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        cell(first.adding(days: week * 7 + column), charges)
                    }
                }
                .frame(height: rowHeight(weeks))
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: CalendarDay, _ charges: [CalendarDay: [Charge]]) -> some View {
        if day.yearMonth == month {
            let items = (charges[day] ?? []).compactMap {
                model.library.subscription($0.subscriptionID)
            }
            DayCell(
                day: day, subscriptions: items, isToday: day == model.today, style: style
            ) {
                openDay = day
            }
            .popover(isPresented: isOpen(day), arrowEdge: .bottom) {
                popover(day, charges[day] ?? [])
            }
        } else {
            RoundedRectangle(cornerRadius: style.radius).fill(Color.cell.opacity(0.45))
                .accessibilityHidden(true)
        }
    }

    private func isOpen(_ day: CalendarDay) -> Binding<Bool> {
        Binding(get: { openDay == day }, set: { if !$0, openDay == day { openDay = nil } })
    }
}
