import SwiftUI

struct OnboardingView: View {
    @Environment(LocalSettings.self) private var settings
    @State private var step = Step.welcome

    private enum Step: Int, CaseIterable { case welcome, reminders, sync }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: symbol)
                .font(.system(size: 40, weight: .medium))
                .frame(width: 92, height: 92)
                .background(Color.control, in: .rect(cornerRadius: 24))
                .accessibilityHidden(true)
            Text(title).font(.title.weight(.bold)).padding(.top, 26)
            Text(text)
                .font(.callout).lineSpacing(5)
                .foregroundStyle(.secondary)
                .padding(.top, 10)
            Spacer()
            dots.padding(.bottom, 24)
            Button(action: act) { Text(action).frame(maxWidth: .infinity) }
                .buttonStyle(PillButtonStyle(isProminent: true, height: 52))
            Button(.onboardingLater, action: advance)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(height: 52)
                .opacity(canSkip ? 1 : 0)
                .disabled(!canSkip)
                .accessibilityHidden(!canSkip)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 400)
        .padding(.horizontal, 24)
        .animation(.snappy, value: step)
    }

    private var hasCloud: Bool { Launch.cloudContainer != nil }

    private var canSkip: Bool { step == .reminders || (step == .sync && hasCloud) }

    private var symbol: String {
        switch step {
        case .welcome: "calendar"
        case .reminders: "bell.badge"
        case .sync: hasCloud ? "icloud" : "lock"
        }
    }

    private var title: LocalizedStringResource {
        switch step {
        case .welcome: "Dues"
        case .reminders: .onboardingRemindersTitle
        case .sync: hasCloud ? .onboardingSyncTitle : .onboardingLocalTitle(Device.name)
        }
    }

    private var text: LocalizedStringResource {
        switch step {
        case .welcome: .onboardingWelcomeText
        case .reminders: .onboardingRemindersText
        case .sync:
            hasCloud ? .onboardingSyncText : .onboardingLocalBackupText
        }
    }

    private var action: LocalizedStringResource {
        switch step {
        case .welcome: .commonContinue
        case .reminders: .onboardingRemindersAction
        case .sync: hasCloud ? .onboardingSyncAction : .onboardingStart
        }
    }

    private var dots: some View {
        HStack(spacing: 7) {
            ForEach(Step.allCases, id: \.self) { item in
                Capsule()
                    .fill(.primary.opacity(item == step ? 0.7 : 0.2))
                    .frame(width: item == step ? 20 : 7, height: 7)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(.onboardingPage(Step.allCases.count, step.rawValue + 1))
    }

    private func act() {
        switch step {
        case .welcome: advance()
        case .reminders:
            Task {
                settings.reminders.isEnabled = await ReminderScheduler.requestPermission()
                advance()
            }
        case .sync:
            settings.syncsWithICloud = hasCloud
            advance()
        }
    }

    private func advance() {
        if let next = Step(rawValue: step.rawValue + 1) {
            step = next
        } else {
            settings.hasOnboarded = true
        }
    }
}
