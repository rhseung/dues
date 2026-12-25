import DuesData
import SwiftUI

/// 저장소를 열지 못해도 앱은 떠서 이유를 보여 준다.
struct Launch {
    static let shared = Launch()

    let model: AppModel?
    let failure: String?
    let isSyncing: Bool

    /// iCloud 없이 빌드한 앱이면 `nil`.
    static let cloudContainer: String? = {
        let container = Bundle.main.object(forInfoDictionaryKey: "DuesICloudContainer")
        return (container as? String).flatMap { $0.isEmpty ? nil : $0 }
    }()

    private init() {
        #if DEBUG
            Self.initializeCloudSchemaIfAsked()
        #endif
        let settings = LocalSettings()
        isSyncing = settings.syncsWithICloud && Self.cloudContainer != nil
        do {
            let store = try DuesStore(cloudContainer: isSyncing ? Self.cloudContainer : nil)
            model = AppModel(store: store, settings: settings)
            failure = nil
        } catch {
            model = nil
            failure = error.localizedDescription
        }
    }

    #if DEBUG
        /// 예: `DUES_INIT_CLOUD_SCHEMA=1 Dues.app/Contents/MacOS/Dues`
        private static func initializeCloudSchemaIfAsked() {
            guard ProcessInfo.processInfo.environment["DUES_INIT_CLOUD_SCHEMA"] != nil else {
                return
            }
            guard let cloudContainer else {
                print("iCloud 없이 빌드한 앱이에요.")
                exit(1)
            }
            do {
                try CloudSync.initializeDevelopmentSchema(container: cloudContainer)
                print("iCloud 개발 저장소에 필드를 모두 만들었어요.")
                exit(0)
            } catch {
                print(error)
                exit(1)
            }
        }
    #endif
}

struct LaunchedView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        if let model = Launch.shared.model {
            content.environment(model).environment(model.settings)
        } else {
            ContentUnavailableView(
                "데이터를 열 수 없어요", systemImage: "externaldrive.badge.exclamationmark",
                description: Text(Launch.shared.failure ?? "")
            )
            .frame(minWidth: 320, minHeight: 260)
        }
    }
}
