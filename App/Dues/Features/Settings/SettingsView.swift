import SwiftUI

struct SettingsView: View {
    @State private var tab: SettingsTab? = .general

    init(tab: SettingsTab = .general) { _tab = State(initialValue: tab) }

    var body: some View {
        NavigationSplitView {
            List(SettingsTab.allCases, selection: $tab) { Label($0.title, systemImage: $0.symbol) }
                .scrollIndicators(.never)
                .frame(minWidth: 214)
                .navigationSplitViewColumnWidth(min: 214, ideal: 214, max: 214)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            SettingsPage(tab: tab ?? .general)
                .formStyle(.cards)
                // 위쪽은 도구 막대가 이미 흐리게 한다.
                // 결제 수단은 카드만 스크롤되어서 화면 안에서 따로 흐리게 한다.
                .fadingScroll(tab == .paymentMethods ? [] : .bottom)
                .navigationTitle((tab ?? .general).title)
                // 버튼이 없는 탭에서도 도구 막대를 남긴다. 없어지면 탭을 바꿀 때마다 창 높이가 달라진다.
                .toolbar { ToolbarSpacer(.flexible) }
        }
        .frame(width: 760, height: 540)
        .background { UnifiedToolbar() }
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
