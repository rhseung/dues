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
                Text(.commandLineCommand)
                Text(explanation)
            }
        } header: {
            Text(.commandLineTitle)
        } footer: {
            Text(.commandLinePathNote)
        }
        // 터미널에서 설치하거나 지우고 돌아올 수 있다.
        .onReceive(NotificationCenter.default.publisher(for: Device.didBecomeActive)) { _ in
            state = Self.link.state
        }
        .confirmationDialog(.commandLineReplaceTitle, isPresented: $isReplacing) {
            Button(.commandLineReplace) {
                perform(orRun: Self.link.installCommand) { try $0.replace() }
            }
            Button(.commonCancel, role: .cancel) {}
        } message: {
            Text(.commandLineReplaceMessage)
        }
        .alert(
            .commandLineManualTitle,
            isPresented: Binding(
                get: { failedCommand != nil }, set: { if !$0 { failedCommand = nil } }),
            presenting: failedCommand
        ) { command in
            Button(.commandLineManualCopy) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(command, forType: .string)
            }
            Button(.commonClose, role: .cancel) {}
        } message: { command in
            Text(.commandLineManualMessage(command))
        }
    }

    @ViewBuilder private var button: some View {
        switch state {
        case .missing:
            Button(.commandLineInstall, action: install)
        case .installed:
            Button(.commandLineRemove) {
                perform(orRun: Self.link.removeCommand) { try $0.remove() }
            }
        case .occupied:
            Button(.commandLineReplaceMenu) { isReplacing = true }
        }
    }

    private var explanation: LocalizedStringResource {
        switch state {
        case .missing: .commandLineMissingNote
        case .installed: .commandLineInstalledNote
        case .occupied: .commandLineOccupiedNote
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
