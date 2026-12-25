import DuesData
import SwiftUI

struct CalendarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.isWide) private var isWide
    @State private var openDay: CalendarDay?
    @State private var next: Sheet?

    var body: some View {
        GeometryReader { proxy in
            content(in: proxy.size)
        }
    }

    private func content(in size: CGSize) -> some View {
        @Bindable var navigation = model.navigation
        let calculator = model.calculator
        let charges = calculator.charges(in: navigation.month.days)
        let style: CalendarStyle = isWide ? .pad : .phone
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            MonthHeader(
                month: $navigation.month, total: calculator.total(of: charges),
                largest: calculator.largest(of: charges))
            Spacer(minLength: 12)
            MonthGrid(
                month: navigation.month, charges: charges, style: style,
                rowHeight: { weeks in
                    // 제목, 요일 줄, 추가 버튼이 쓰는 높이를 뺀다.
                    let height = (size.height - 280) / CGFloat(weeks) - style.spacing
                    return min(max(height, 36), isWide ? 122 : 61)
                }, openDay: isWide ? $openDay : daySheet,
                popover: { day, charges in
                    DayPopover(day: day, charges: charges) {
                        next = $0
                        openDay = nil
                    }
                    // 팝오버가 닫히는 중에는 시트를 띄울 수 없다.
                    .onDisappear {
                        if let next { navigation.sheet = next }
                        next = nil
                    }
                }
            )
            Button("구독 추가", systemImage: "plus") { navigation.sheet = .presets(startDay: nil) }
                .buttonStyle(PillButtonStyle(height: 46))
                .keyboardShortcut("n")
                .padding(.top, 20)
                .padding(.bottom, isWide ? 16 : 2)
        }
        .padding(.horizontal, isWide ? 32 : 18)
        .contentShape(.rect)
        .gesture(swipe)
    }

    /// 아이폰에서는 날짜를 팝오버 대신 시트로 연다.
    private var daySheet: Binding<CalendarDay?> {
        Binding(get: { nil }, set: { day in day.map { model.navigation.sheet = .day($0) } })
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 30).onEnded { drag in
            let (x, y) = (drag.translation.width, drag.translation.height)
            guard abs(x) > 60, abs(x) > abs(y) * 2 else { return }
            withAnimation(.snappy) {
                model.navigation.month = model.navigation.month.adding(months: x < 0 ? 1 : -1)
            }
        }
    }
}

extension CalendarStyle {
    fileprivate static let phone = CalendarStyle(
        spacing: 5, radius: 14, weekdaySize: 12, numberSize: 11, numberInset: 5
    ) { cell, count in
        fitted(28, count: count, in: cell.width - 8)
    }

    fileprivate static let pad = CalendarStyle(
        spacing: 8, radius: 20, weekdaySize: 13, numberSize: 15, numberInset: 9
    ) { cell, count in
        fitted(min(cell.width, cell.height) * 0.66, count: count, in: cell.width - 16)
    }

    /// 로고를 겹쳐 놓아도 칸을 넘지 않는 크기.
    private static func fitted(_ size: CGFloat, count: Int, in width: CGFloat) -> CGFloat {
        min(size, width / (1 + 0.625 * CGFloat(max(count, 1) - 1)))
    }
}
