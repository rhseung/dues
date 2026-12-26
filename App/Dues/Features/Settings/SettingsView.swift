import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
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
                .formStyle(.cards)
                // 위쪽은 도구 막대가 이미 흐리게 한다.
                // 결제 수단은 카드만 스크롤되어서 화면 안에서 따로 흐리게 한다.
                .fadingScroll(tab == .paymentMethods ? [] : .bottom)
                .navigationTitle((tab ?? .general).rawValue)
                // 버튼이 없는 탭에서도 도구 막대를 남긴다. 없어지면 탭을 바꿀 때마다 창 높이가 달라진다.
                .toolbar { ToolbarSpacer(.flexible) }
        }
        .frame(width: 760, height: 540)
        .background { UnifiedToolbar() }
    }

    @ViewBuilder private var page: some View {
        switch tab ?? .general {
        case .general: GeneralSettings()
        case .reminders: ReminderSettingsPage()
        case .categories: CategorySettings()
        case .paymentMethods: PaymentMethodSettings(.init(in: model.workspace))
        case .lists: ListSettings()
        case .data: DataSettings()
        case .about: AboutSettings()
        }
    }
}

/// 설정 창은 도구 막대 버튼을 제목 아래에 따로 놓고 창을 그만큼 키운다. `windowToolbarStyle`은 이 창에 듣지 않는다.
private struct UnifiedToolbar: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Setter() }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class Setter: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.toolbarStyle = .unified
        }
    }
}
