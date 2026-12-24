import DuesData
import SwiftUI

@main
struct DuesApp: App {
    private let launch = Launch()

    var body: some Scene {
        Window("Dues", id: "main") {
            LaunchedView(launch: launch) { model in MainView(today: model.today) }
                .containerBackground(Color(light: "FFFFFF", dark: "2B2B2D"), for: .window)
        }
        .windowResizability(.contentSize)
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands { DuesCommands() }
    }
}

/// 저장소를 열지 못해도 앱은 떠서 이유를 보여 준다.
struct Launch {
    let model: AppModel?
    let failure: String?

    init() {
        do {
            let model = AppModel(store: try DuesStore(), settings: LocalSettings())
            model.start()
            self.model = model
            failure = nil
        } catch {
            model = nil
            failure = error.localizedDescription
        }
    }
}

struct LaunchedView<Content: View>: View {
    let launch: Launch
    @ViewBuilder let content: (AppModel) -> Content

    var body: some View {
        if let model = launch.model {
            content(model).environment(model).environment(model.settings)
        } else {
            ContentUnavailableView(
                "데이터를 열 수 없어요", systemImage: "externaldrive.badge.exclamationmark",
                description: Text(launch.failure ?? "")
            )
            .frame(width: 420, height: 260)
        }
    }
}

struct DuesCommands: Commands {
    @FocusedValue(\.sheet) private var sheet

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("구독 추가…") { sheet?.wrappedValue = .presets(startDay: nil) }
                .keyboardShortcut("n")
                .disabled(sheet == nil)
        }
    }
}
