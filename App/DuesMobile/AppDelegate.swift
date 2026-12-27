import SwiftUI

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        ReminderResponder.shared.start()
        // iCloud가 앱을 뒤에서 깨우면 화면 없이도 저장소를 열어야 바뀐 내용을 받는다.
        if LocalSettings().hasOnboarded { Launch.shared.model?.start() }
        return true
    }
}
