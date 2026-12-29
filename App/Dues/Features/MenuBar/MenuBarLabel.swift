import DuesCore
import SwiftUI

struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel?

    var body: some View {
        Image(systemName: "calendar.badge.clock")
            .onChange(of: model?.navigation.wantsWindow, initial: true) {
                guard let navigation = model?.navigation, navigation.wantsWindow else { return }
                navigation.wantsWindow = false
                NSApp.activate()
                openWindow(id: "main")
            }
        if let model, let next = model.menuBar.upcoming(1).first {
            Text(next.charge.day.countdown(from: model.today))
                .accessibilityLabel(
                    .menuBarNextPayment(
                        next.subscription.name,
                        String(localized: next.charge.day.relativeText(from: model.today)))
                )
        }
    }
}
