import SwiftUI

struct SettingsView: View {
    @State private var tab: Tab? = .general

    enum Tab: String, CaseIterable, Identifiable {
        case general = "일반"
        case reminders = "알림"
        case categories = "카테고리"
        case paymentMethods = "결제 수단"
        case lists = "목록"
        case data = "iCloud와 데이터"
        case about = "정보"

        var id: Self { self }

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

    init(tab: Tab = .general) { _tab = State(initialValue: tab) }

    var body: some View {
        NavigationSplitView {
            List(Tab.allCases, selection: $tab) { Label($0.rawValue, systemImage: $0.symbol) }
                .scrollIndicators(.never)
                .frame(minWidth: 214)
                .navigationSplitViewColumnWidth(min: 214, ideal: 214, max: 214)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            page
                .formStyle(.grouped)
                // 위쪽은 도구 막대가 이미 흐리게 한다.
                .fadingScroll(.bottom)
                .navigationTitle((tab ?? .general).rawValue)
        }
        .frame(width: 760, height: 540)
    }

    @ViewBuilder private var page: some View {
        switch tab ?? .general {
        case .general: GeneralSettings()
        case .reminders: ReminderSettingsPage()
        case .categories: CategorySettings()
        case .paymentMethods: PaymentMethodSettings()
        case .lists: ListSettings()
        case .data: DataSettings()
        case .about: AboutSettings()
        }
    }
}
