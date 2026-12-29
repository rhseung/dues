import DuesCore
import SwiftUI
import UserNotifications

struct ReminderSections: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    @State private var status = UNAuthorizationStatus.notDetermined
    @State private var testResult: LocalizedStringResource?

    var body: some View {
        @Bindable var settings = settings
        Group {
            Section {
                // 묶음에 붙이면 안의 줄마다 한 번씩 실행된다.
                Toggle(.remindersPayment, isOn: $settings.reminders.isEnabled)
                    .onChange(of: settings.reminders) { model.rescheduleReminders() }
                    .task { await refresh() }
                    .onReceive(
                        NotificationCenter.default.publisher(for: Device.didBecomeActive)
                    ) { _ in Task { await refresh() } }
                if needsPermission, status != .authorized {
                    LabeledContent(
                        status == .denied ? .remindersBlocked : .remindersNotAllowed
                    ) {
                        Button(
                            status == .denied
                                ? .remindersOpenSettings(String(localized: Device.settingsApp))
                                : .remindersAllow, action: allow)
                    }
                }
            }
            Section(.remindersSchedule) {
                ReminderTimeRow(label: .remindersNumbered(1), time: $settings.reminders.first)
                ReminderTimeRow(label: .remindersNumbered(2), time: $settings.reminders.second)
            }
            .disabled(!settings.reminders.isEnabled)
            plannedCancel
            Section {
                Toggle(isOn: $settings.reminders.remindsTrialEnd) {
                    Text(.remindersTrialEnd)
                    Text(.remindersTrialEndNote)
                }
                .disabled(!settings.reminders.isEnabled)
                LabeledContent(.remindersTest) {
                    // 묶지 않으면 iOS에서 위아래로 쌓인다.
                    HStack(spacing: 8) {
                        if let testResult { Text(testResult) }
                        Button(.remindersSend, action: sendTest).disabled(status != .authorized)
                    }
                }
            } footer: {
                Text(.remindersFocusNote)
            }
        }
    }

    private var needsPermission: Bool {
        settings.reminders.isEnabled || !settings.reminders.plannedCancel.isEmpty
    }

    private var plannedCancel: some View {
        @Bindable var settings = settings
        let count = settings.reminders.plannedCancelCount
        return Section {
            LabeledContent(.remindersCount) {
                Stepper(
                    count == 0 ? .commonNone : .remindersTimes(count),
                    value: $settings.reminders.plannedCancelCount,
                    in: ReminderSettings.allowedPlannedCancelCounts
                )
                .fixedSize()
            }
            ForEach(0..<count, id: \.self) { index in
                ReminderTimeRow(
                    label: .remindersNumbered(index + 1), time: plannedCancelTime(index),
                    allowsNone: false)
            }
        } header: {
            Text(.remindersPlannedCancel)
        } footer: {
            Text(.remindersPlannedCancelNote)
        }
    }

    // 횟수를 줄이는 동안에는 사라질 줄이 없는 칸을 읽을 수 있다.
    private func plannedCancelTime(_ index: Int) -> Binding<ReminderTime?> {
        Binding(
            get: {
                let times = settings.reminders.plannedCancel
                return times.indices.contains(index) ? times[index] : nil
            },
            set: {
                guard let new = $0, settings.reminders.plannedCancel.indices.contains(index)
                else { return }
                settings.reminders.plannedCancel[index] = new
            })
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
                testResult = .remindersSent
            } catch {
                testResult = .remindersSendFailed
            }
        }
    }
}
