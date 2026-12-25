import SwiftUI
import UserNotifications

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

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        // iCloud가 앱을 뒤에서 깨우면 화면 없이도 저장소를 열어야 바뀐 내용을 받는다.
        if LocalSettings().hasOnboarded { Launch.shared.model?.start() }
        return true
    }

    // 앱을 보고 있을 때도 알림을 띄운다. 테스트 알림은 늘 앱을 보고 있을 때 온다.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
