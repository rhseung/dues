import DuesData
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        if Launch.shared.startsHidden { NSApp.setActivationPolicy(.accessory) }
        ReminderResponder.shared.start()
        Launch.shared.model?.start()
    }

    // 창을 닫아도 메뉴 막대와 알림은 계속 돌아야 한다.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

extension Launch {
    var startsHidden: Bool {
        guard let settings = model?.settings else { return false }
        return settings.menuBarOnly && settings.hasOnboarded
    }
}
