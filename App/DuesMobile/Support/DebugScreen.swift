#if DEBUG
    import DuesCore
    import DuesData
    import DuesFeatures
    import Foundation

    /// 화면을 눌러 보지 않고 바로 연다. 예: `SIMCTL_CHILD_DUES_SCREEN=detail:Netflix xcrun simctl launch …`
    enum DebugScreen {
        static func open(in model: AppModel) {
            let parts = (ProcessInfo.processInfo.environment["DUES_SCREEN"] ?? "")
                .split(separator: ":", maxSplits: 1).map(String.init)
            guard let screen = parts.first else { return }
            let navigation = model.navigation
            switch screen {
            case "table": navigation.mode = .table
            case "stats": navigation.mode = .stats
            case "import":
                let url = URL(filePath: parts.last ?? "")
                Task { await model.readImport(url, title: "App Store") }
            case "statspage", "donut":
                if screen == "donut" { navigation.chart = .category }
                navigation.showsStats = true
            default:
                navigation.sheet =
                    sheet(screen, day: parts.last.flatMap(CalendarDay.init(iso:)))
                    ?? sheet(screen, name: parts.last, in: model)
            }
        }

        private static func sheet(_ screen: String, day: CalendarDay?) -> Sheet? {
            switch screen {
            case "day": day.map(Sheet.day)
            case "list": .list
            case "settings": .settings
            case "presets": .presets(startDay: nil)
            default: nil
            }
        }

        private static func sheet(_ screen: String, name: String?, in model: AppModel) -> Sheet? {
            if screen == "add" {
                let preset = name.flatMap(ServicePreset.matching)
                return .add(EditorSeed(preset: preset, startDay: model.today))
            }
            guard let id = model.library.subscriptions.first(where: { $0.name == name })?.id
            else { return nil }
            switch screen {
            case "edit": return .edit(id)
            case "detail": return .detail(id)
            case "prices": return .priceHistory(id)
            default: return nil
            }
        }
    }
#endif
