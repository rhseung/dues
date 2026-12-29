import Foundation

/// 설정의 탭. Mac의 창, 아이패드의 시트, 아이폰의 목록이 같은 이름과 아이콘을 쓴다.
enum SettingsTab: String, CaseIterable, Identifiable {
    case general, reminders, categories, paymentMethods, lists, data, about

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .general: .settingsTabGeneral
        case .reminders: .settingsTabReminders
        case .categories: .settingsTabCategories
        case .paymentMethods: .settingsTabPaymentMethods
        case .lists: .settingsTabLists
        case .data: .settingsTabData
        case .about: .settingsTabAbout
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .reminders: "bell"
        case .categories: "tag"
        case .paymentMethods: "creditcard"
        case .lists: "list.bullet"
        case .data: "icloud"
        case .about: "info.circle"
        }
    }
}
