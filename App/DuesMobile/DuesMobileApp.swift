import SwiftUI

@main
struct DuesMobileApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var settings = LocalSettings()

    var body: some Scene {
        WindowGroup {
            Group {
                // 저장소는 열 때만 iCloud를 켤 수 있어서, 첫 안내에서 고른 다음에 연다.
                if settings.hasOnboarded {
                    LaunchedView { RootView() }
                } else {
                    OnboardingView().environment(settings)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.window)
        }
    }
}
