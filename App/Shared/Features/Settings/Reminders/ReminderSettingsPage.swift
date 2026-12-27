import DuesData
import SwiftUI
import UserNotifications

struct ReminderSettingsPage: View {
    var body: some View { Form { ReminderSections().settingsRows() } }
}
