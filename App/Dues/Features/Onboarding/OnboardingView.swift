import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @State private var step = 0

    private struct Page {
        let symbol: String
        let title: LocalizedStringResource
        let text: LocalizedStringResource
        let action: LocalizedStringResource
    }

    private static let pages = [
        Page(
            symbol: "calendar", title: "Dues",
            text: .onboardingWelcomeText,
            action: .commonContinue),
        Page(
            symbol: "bell.badge", title: .onboardingRemindersTitle,
            text: .onboardingRemindersText,
            action: .onboardingRemindersAction),
        Page(
            symbol: "lock", title: .onboardingLocalTitle(Device.name),
            text: .onboardingLocalSyncText,
            action: .onboardingStart),
    ]

    var body: some View {
        let page = Self.pages[step]
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: page.symbol)
                .font(.system(size: 38, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: 84, height: 84)
                .background(Color.control, in: .rect(cornerRadius: 22))
                .accessibilityHidden(true)
            Text(page.title).font(.system(size: 22, weight: .bold)).padding(.top, 22)
            Text(page.text)
                .font(.system(size: 13)).lineSpacing(4)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)
                .padding(.top, 8)
            Spacer()
            HStack(spacing: 7) {
                ForEach(Self.pages.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? Color.primary.opacity(0.7) : .primary.opacity(0.2))
                        .frame(width: index == step ? 20 : 7, height: 7)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(.onboardingPage(Self.pages.count, step + 1))
            .padding(.bottom, 18)
            HStack(spacing: 8) {
                if step == 1 {
                    Button {
                        advance()
                    } label: {
                        Text(.onboardingLater).frame(width: 140)
                    }
                }
                Button(action: act) { Text(page.action).frame(width: 140) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(.bottom, 24)
        .frame(width: 520, height: 388)
        .animation(.snappy, value: step)
    }

    private func act() {
        guard step == 1 else { return advance() }
        Task {
            settings.reminders.isEnabled = await ReminderScheduler.requestPermission()
            model.rescheduleReminders()
            advance()
        }
    }

    private func advance() {
        if step + 1 < Self.pages.count { step += 1 } else { settings.hasOnboarded = true }
    }
}
