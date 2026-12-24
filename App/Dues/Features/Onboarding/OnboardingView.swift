import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @State private var step = 0

    private struct Page {
        let symbol: String
        let title: String
        let text: String
        let action: String
    }

    private static let pages = [
        Page(
            symbol: "calendar", title: "Dues에 오신 걸 환영해요",
            text: "매달 나가는 구독 결제를 달력 한 장으로 보여 드려요. 언제 얼마가 나가는지 한눈에 볼 수 있어요.",
            action: "계속"),
        Page(
            symbol: "bell.badge", title: "결제 전에 알려 드릴게요",
            text: "결제일 하루 전 오전 9시에 알림을 보내요. 무료 체험이 끝나기 전에도 알려 드려요. 시각은 설정에서 바꿀 수 있어요.",
            action: "알림 허용"),
        Page(
            symbol: "lock", title: "데이터는 이 Mac에만 저장돼요",
            text: "계정도 서버도 없어요. 다른 Mac과 맞추고 싶으면 설정의 iCloud와 데이터에서 동기화나 백업을 켜세요.",
            action: "시작하기"),
    ]

    var body: some View {
        let page = Self.pages[step]
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: page.symbol)
                .font(.system(size: 38, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "9A8CFF"), Color(hex: "6A58F0")], startPoint: .top,
                        endPoint: .bottom), in: .rect(cornerRadius: 22)
                )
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
                        .fill(index == step ? Color.accentPurple : .primary.opacity(0.2))
                        .frame(width: index == step ? 20 : 7, height: 7)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("\(Self.pages.count)쪽 중 \(step + 1)쪽")
            .padding(.bottom, 18)
            HStack(spacing: 8) {
                if step == 1 {
                    Button {
                        advance()
                    } label: {
                        Text("나중에").frame(width: 120)
                    }
                }
                Button(action: act) { Text(page.action).frame(width: 120) }
                    .buttonStyle(.borderedProminent)
                    .tint(.accentPurple)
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
