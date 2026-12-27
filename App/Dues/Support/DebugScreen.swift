#if DEBUG
    import DuesData
    import DuesFeatures
    import Foundation
    import SwiftUI

    /// 화면을 눌러 보지 않고 바로 연다. 예: `open --env DUES_SCREEN=detail:Netflix Dues.app`
    enum DebugScreen {
        /// 명령줄 도구 설치를 시험할 때 `~/.local/bin` 대신 쓰는 폴더.
        static var linkDirectory: URL? {
            ProcessInfo.processInfo.environment["DUES_LINK_DIR"].map {
                URL(filePath: $0, directoryHint: .isDirectory)
            }
        }

        static var window: AnyView? {
            let parts = (ProcessInfo.processInfo.environment["DUES_SCREEN"] ?? "")
                .split(separator: ":", maxSplits: 1).map(String.init)
            switch parts.first {
            case "settings":
                return AnyView(
                    SettingsView(tab: parts.last.flatMap(SettingsView.Tab.init) ?? .general))
            case "menubar": return AnyView(MenuBarView())
            case "day": return AnyView(NextDay())
            case "palette":
                return AnyView(
                    IconEditor(
                        icon: .constant(ServicePreset.all[0].icon), name: ServicePreset.all[0].name)
                )
            case "onboarding": return AnyView(OnboardingView())
            default: return nil
            }
        }

        static func open(in model: AppModel) {
            switch ProcessInfo.processInfo.environment["DUES_SCREEN"] {
            case "table": model.navigation.mode = .table
            case "stats": model.navigation.mode = .stats
            case "donut":
                model.navigation.mode = .stats
                model.navigation.chart = .category
            case let path? where path.hasPrefix("import:"):
                let url = URL(filePath: String(path.dropFirst(7)))
                Task { await model.readImport(url, title: "App Store") }
            default: model.navigation.sheet = model.navigation.sheet ?? sheet(in: model)
            }
        }

        private static func sheet(in model: AppModel) -> Sheet? {
            let parts = (ProcessInfo.processInfo.environment["DUES_SCREEN"] ?? "")
                .split(separator: ":", maxSplits: 1).map(String.init)
            guard let screen = parts.first else { return nil }
            let id = model.library.subscriptions.first { $0.name == parts.last }?.id
            switch screen {
            case "presets": return .presets(startDay: nil)
            case "add":
                let preset = parts.last.flatMap(ServicePreset.matching)
                return .add(EditorSeed(preset: preset, startDay: model.today))
            case "logos": return .logos
            case "edit": return id.map(Sheet.edit)
            case "detail": return id.map(Sheet.detail)
            case "prices": return id.map(Sheet.priceHistory)
            default: return nil
            }
        }
    }

    private struct NextDay: View {
        @Environment(AppModel.self) private var model

        var body: some View {
            if let day = model.upcoming(1).first?.charge.day {
                DayPopover(
                    day: day, charges: model.calculator.charges(in: day...day),
                    sheet: .constant(nil), close: {})
            }
        }
    }

    struct LogoSheet: View {
        var body: some View {
            LazyVGrid(columns: Array(repeating: GridItem(), count: 11)) {
                ForEach(ServicePreset.all) { preset in
                    VStack {
                        ServiceIconView(icon: preset.icon, name: preset.name, size: 48)
                        Text(preset.name).font(.system(size: 9)).lineLimit(1)
                    }
                }
            }
            .padding()
            .frame(width: 860)
        }
    }
#endif
