import DuesData
import SwiftUI

extension EnvironmentValues {
    /// 아이패드의 넓은 배치. 시트 안에서는 크기 등급이 늘 좁게 나와서 따로 넘긴다.
    @Entry var isWide = false
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        @Bindable var navigation = model.navigation
        let isWide = sizeClass == .regular
        VStack(spacing: 0) {
            TopBar()
            page(isWide: isWide)
        }
        .sheets($navigation.sheet)
        .environment(\.isWide, isWide)
        .onAppear {
            model.start()
            #if DEBUG
                DebugScreen.open(in: model)
            #endif
        }
    }

    @ViewBuilder private func page(isWide: Bool) -> some View {
        switch model.navigation.mode {
        case .table where isWide: SubscriptionTable()
        case .stats where isWide: StatsView()
        // 시트의 키보드가 올라와도 뒤의 칸 높이가 줄지 않게 한다.
        default: CalendarView().ignoresSafeArea(.keyboard)
        }
    }
}
