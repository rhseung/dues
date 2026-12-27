import DuesData
import SwiftUI

struct CommandLineSection: View {
    @State private var state = Self.link.state
    @State private var isReplacing = false
    @State private var failedCommand: String?

    private static let link = CommandLineLink(
        app: Bundle.main.bundleURL, directory: linkDirectory)

    private static var linkDirectory: URL {
        #if DEBUG
            if let directory = DebugScreen.linkDirectory { return directory }
        #endif
        return CommandLineLink.defaultDirectory
    }

    var body: some View {
        Section {
            LabeledContent {
                button
            } label: {
                Text("dues 명령")
                Text(explanation)
            }
        } header: {
            Text("명령줄 도구")
        } footer: {
            Text("~/.local/bin이 PATH에 있어야 dues만 입력해 실행할 수 있어요.")
        }
        // 터미널에서 설치하거나 지우고 돌아올 수 있다.
        .onReceive(NotificationCenter.default.publisher(for: Device.didBecomeActive)) { _ in
            state = Self.link.state
        }
        .confirmationDialog("지금 있는 dues를 바꿀까요?", isPresented: $isReplacing) {
            Button("바꾸기") {
                perform(orRun: Self.link.installCommand) { try $0.replace() }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("~/.local/bin에 있는 dues를 지우고 이 앱의 dues를 연결해요. 구독 데이터는 그대로 남아요.")
        }
        .alert(
            "터미널에서 직접 해야 해요",
            isPresented: Binding(
                get: { failedCommand != nil }, set: { if !$0 { failedCommand = nil } }),
            presenting: failedCommand
        ) { command in
            Button("명령 복사") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(command, forType: .string)
            }
            Button("닫기", role: .cancel) {}
        } message: { command in
            Text("앱이 ~/.local/bin을 바꾸지 못했어요. 터미널에서 이 명령을 실행하세요.\n\n\(command)")
        }
    }

    @ViewBuilder private var button: some View {
        switch state {
        case .missing:
            Button("설치", action: install)
        case .installed:
            Button("제거") { perform(orRun: Self.link.removeCommand) { try $0.remove() } }
        case .occupied:
            Button("바꾸기…") { isReplacing = true }
        }
    }

    private var explanation: String {
        switch state {
        case .missing: "터미널과 AI 도구에서 구독을 조회하고 고칠 수 있어요."
        case .installed: "설치했어요. 앱을 업데이트하면 함께 업데이트돼요."
        case .occupied: "따로 설치한 dues가 있어요. 바꾸면 앱과 함께 업데이트돼요."
        }
    }

    private func install() {
        // 화면을 그린 뒤에 다른 dues가 생겼으면 묻지 않고 덮지 않는다.
        state = Self.link.state
        if state == .occupied {
            isReplacing = true
        } else {
            perform(orRun: Self.link.installCommand) { try $0.install() }
        }
    }

    private func perform(
        orRun command: String, _ action: (CommandLineLink) throws -> Void
    ) {
        do {
            try action(Self.link)
        } catch {
            failedCommand = command
        }
        state = Self.link.state
    }
}
