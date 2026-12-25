import DuesData
import SwiftUI
import UserNotifications

struct ReminderSettingsPage: View {
    var body: some View { Form { ReminderSections().settingsRows() } }
}

struct ReminderSections: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    @State private var status = UNAuthorizationStatus.notDetermined
    @State private var testResult: String?

    var body: some View {
        @Bindable var settings = settings
        Group {
            Section {
                // 묶음에 붙이면 안의 줄마다 한 번씩 실행된다.
                Toggle("결제 알림", isOn: $settings.reminders.isEnabled)
                    .onChange(of: settings.reminders) { model.rescheduleReminders() }
                    .task { await refresh() }
                    .onReceive(
                        NotificationCenter.default.publisher(for: Device.didBecomeActive)
                    ) { _ in Task { await refresh() } }
                if settings.reminders.isEnabled, status != .authorized {
                    LabeledContent(status == .denied ? "알림이 막혀 있어요" : "알림을 아직 허용하지 않았어요") {
                        Button(
                            status == .denied ? "\(Device.settingsApp) 열기" : "알림 허용", action: allow)
                    }
                }
            }
            Section("미리 알림") {
                ReminderTimeRow(label: "첫 번째 알림", time: $settings.reminders.first)
                ReminderTimeRow(label: "두 번째 알림", time: $settings.reminders.second)
            }
            .disabled(!settings.reminders.isEnabled)
            Section {
                Toggle(isOn: $settings.reminders.remindsTrialEnd) {
                    Text("무료 체험 종료 알림")
                    Text("체험이 유료로 바뀌기 전에 알려 줘요.")
                }
                .disabled(!settings.reminders.isEnabled)
                LabeledContent("테스트 알림") {
                    // 묶지 않으면 iOS에서 위아래로 쌓인다.
                    HStack(spacing: 8) {
                        if let testResult { Text(testResult) }
                        Button("보내기", action: sendTest).disabled(status != .authorized)
                    }
                }
            } footer: {
                Text("집중 모드가 켜져 있으면 알림이 나타나지 않을 수 있어요.")
            }
        }
    }

    private func refresh() async {
        let latest = await UNUserNotificationCenter.current().notificationSettings()
            .authorizationStatus
        guard latest != status else { return }
        status = latest
        model.rescheduleReminders()
    }

    private func allow() {
        if status == .denied {
            if let url = Device.notificationSettings { openURL(url) }
        } else {
            Task {
                _ = await ReminderScheduler.requestPermission()
                await refresh()
            }
        }
    }

    private func sendTest() {
        Task {
            do {
                try await ReminderScheduler.sendTest()
                testResult = "보냈어요"
            } catch {
                testResult = "보내지 못했어요"
            }
        }
    }
}

private struct ReminderTimeRow: View {
    let label: String
    @Binding var time: ReminderTime?

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 8) {
                Picker("날짜", selection: days) {
                    Text("없음").tag(Int?.none)
                    ForEach([0, 1, 2, 3, 5, 7, 14], id: \.self) { days in
                        Text(days == 0 ? "당일" : "\(days)일 전").tag(Optional(days))
                    }
                }
                .compactMenu()
                if time != nil {
                    DatePicker("시각", selection: clock, displayedComponents: .hourAndMinute)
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
