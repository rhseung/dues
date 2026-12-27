import SwiftUI

struct SettingsPage: View {
    @Environment(AppModel.self) private var model
    let tab: SettingsTab
    /// 결제 수단은 카드만 스크롤되어서 화면 안에서 따로 흐리게 한다.
    var fadingEdges: Edge.Set = .bottom

    var body: some View {
        switch tab {
        case .general: GeneralSettings()
        case .reminders: ReminderSettingsPage()
        case .categories: CategorySettings()
        case .paymentMethods:
            PaymentMethodSettings(.init(in: model.workspace), fadingEdges: fadingEdges)
        case .lists: ListSettings()
        case .data: DataSettings()
        case .about: AboutSettings()
        }
    }
}
