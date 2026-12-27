/// 설정의 탭. Mac의 창, 아이패드의 시트, 아이폰의 목록이 같은 이름과 아이콘을 쓴다.
enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "일반"
    case reminders = "알림"
    case categories = "카테고리"
    case paymentMethods = "결제 수단"
    case lists = "목록"
    case data = "iCloud와 데이터"
    case about = "정보"

    var id: Self { self }
    var title: String { rawValue }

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
