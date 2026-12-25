#if DEBUG
    import DuesData
    import Foundation

    /// 화면을 눌러 보지 않고 바로 연다. 예: `SIMCTL_CHILD_DUES_SCREEN=detail:Netflix xcrun simctl launch …`
    enum DebugScreen {
        static func open(in model: AppModel) {
            let parts = (ProcessInfo.processInfo.environment["DUES_SCREEN"] ?? "")
                .split(separator: ":", maxSplits: 1).map(String.init)
            guard let screen = parts.first else { return }
            let id = model.library.subscriptions.first { $0.name == parts.last }?.id
            let navigation = model.navigation
            switch screen {
            case "day":
                navigation.sheet = parts.last.flatMap(CalendarDay.init(iso:)).map(Sheet.day)
            case "list": navigation.sheet = .list
            case "statsheet": navigation.sheet = .stats
            case "donut":
                navigation.chart = .category
                navigation.sheet = .stats
            case "settings": navigation.sheet = .settings
            case "table": navigation.mode = .table
            case "stats": navigation.mode = .stats
            case "presets": navigation.sheet = .presets(startDay: nil)
            case "add":
                let preset = parts.last.flatMap(ServicePreset.matching)
                navigation.sheet = .add(EditorSeed(preset: preset, startDay: model.today))
            case "edit": navigation.sheet = id.map(Sheet.edit)
            case "detail": navigation.sheet = id.map(Sheet.detail)
            case "prices": navigation.sheet = id.map(Sheet.priceHistory)
            case "import":
                let url = URL(filePath: parts.last ?? "")
                Task { await model.readImport(url, title: "App Store") }
            default: break
            }
        }
    }
#endif
