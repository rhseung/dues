import DuesCore
import SwiftUI
import UserNotifications

struct ReminderTimeRow: View {
    let label: LocalizedStringResource
    @Binding var time: ReminderTime?
    var allowsNone = true

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                Picker(.remindersDay, selection: days) {
                    if allowsNone { Text(.commonNone).tag(Int?.none) }
                    ForEach([0, 1, 2, 3, 5, 7, 14], id: \.self) { days in
                        Text(Reminder.daysBefore(days).label).tag(Optional(days))
                    }
                }
                .compactMenu()
                if time != nil {
                    DatePicker(
                        .remindersTime, selection: clock, displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                }
            }
        }
    }

    private var days: Binding<Int?> {
        Binding(
            get: { time?.daysBefore },
            set: { new in
                time = new.map {
                    ReminderTime(daysBefore: $0, hour: time?.hour ?? 9, minute: time?.minute ?? 0)
                }
            })
    }

    private var clock: Binding<Date> {
        let calendar = Calendar.current
        return Binding(
            get: {
                calendar.date(
                    bySettingHour: time?.hour ?? 9, minute: time?.minute ?? 0, second: 0, of: .now)
                    ?? .now
            },
            set: {
                time?.hour = calendar.component(.hour, from: $0)
                time?.minute = calendar.component(.minute, from: $0)
            })
    }
}
