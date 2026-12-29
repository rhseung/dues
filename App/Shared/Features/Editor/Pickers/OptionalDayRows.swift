import DuesCore
import SwiftUI

/// 켜면 아래에 날짜 줄과, 그 날짜에 무슨 일이 생기는지 알려 주는 설명이 나온다.
struct OptionalDayRows: View {
    let toggle: LocalizedStringResource
    let label: LocalizedStringResource
    @Binding var day: CalendarDay?
    let initial: CalendarDay
    let earliest: CalendarDay
    let explanation: String?

    var body: some View {
        PanelRow(label: toggle) {
            Toggle(toggle, isOn: Binding(get: { day != nil }, set: { day = $0 ? initial : nil }))
                .labelsHidden()
                .toggleStyle(.switch)
        }
        if let current = day {
            VStack(alignment: .leading, spacing: 0) {
                PanelRow(label: label) {
                    DatePicker(
                        label,
                        selection: Binding(get: { current.date }, set: { day = CalendarDay($0) }),
                        in: earliest.date..., displayedComponents: .date
                    )
                    .labelsHidden()
                }
                if let explanation {
                    Text(explanation)
                        .font(.panelNote)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 10)
                }
            }
        }
    }
}
