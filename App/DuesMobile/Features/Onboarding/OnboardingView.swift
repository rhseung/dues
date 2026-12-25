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
            Button("나중에", action: advance)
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

    private var title: String {
        switch step {
        case .welcome: "Dues에 오신 걸 환영해요"
        case .reminders: "결제 전에 알려 드릴게요"
        case .sync: hasCloud ? "Mac과 같은 구독을 봐요" : "데이터는 이 \(Device.name)에만 저장돼요"
        }
    }

    private var text: String {
        switch step {
        case .welcome: "매달 나가는 구독 결제를 달력 한 장으로 보여 드려요. 언제 얼마가 나가는지 한눈에 볼 수 있어요."
        case .reminders:
            "결제일 하루 전 오전 9시에 알림을 보내요. 무료 체험이 끝나기 전에도 알려 드려요. 시각은 설정에서 바꿀 수 있어요."
        case .sync:
            hasCloud
                ? "같은 Apple 계정의 iPhone, iPad, Mac이 iCloud로 구독을 맞춰요. 계정을 새로 만들지 않아도 돼요."
                : "계정도 서버도 없어요. 다른 기기로 옮기려면 설정에서 백업 파일을 저장하세요."
        }
    }

    private var action: String {
        switch step {
        case .welcome: "계속"
        case .reminders: "알림 허용"
        case .sync: hasCloud ? "iCloud로 맞추기" : "시작하기"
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
        .accessibilityLabel("\(Step.allCases.count)쪽 중 \(step.rawValue + 1)쪽")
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
