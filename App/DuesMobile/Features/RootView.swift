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
        Group {
            if isWide {
                VStack(spacing: 0) {
                    // 통계 바탕의 색이 막대 뒤까지 번져서 막대를 위에 둔다.
                    TopBar().zIndex(1)
                    wideContent
                }
            } else {
                NavigationStack {
                    phoneContent
                        .navigationDestination(isPresented: $navigation.showsStats) { StatsPage() }
                }
            }
        }
        .onChange(of: isWide) { navigation.move(toWide: isWide) }
        .sheets($navigation.sheet)
        .environment(\.isWide, isWide)
        .onAppear {
            model.start()
            #if DEBUG
                DebugScreen.open(in: model)
            #endif
        }
    }

    @ViewBuilder private var wideContent: some View {
        switch model.navigation.mode {
        case .calendar: calendar
        case .table: SubscriptionTable()
        case .stats: StatsView()
        }
    }

    // 시트의 키보드가 올라와도 뒤의 칸 높이가 줄지 않게 한다.
    private var calendar: some View { CalendarView().ignoresSafeArea(.keyboard) }

    private var phoneContent: some View {
        VStack(spacing: 0) {
            TopBar()
            calendar
        }
        .background(Color.window)
        .navigationTitle(Device.mainScreen)
        .toolbarVisibility(.hidden, for: .navigationBar)
    }
}

extension Navigation {
    /// 아이패드 창의 너비가 바뀌어도 보던 통계를 이어서 보여 준다.
    fileprivate func move(toWide isWide: Bool) {
        if isWide {
            if showsStats { mode = .stats }
            showsStats = false
        } else if mode == .stats {
            mode = .calendar
            showsStats = true
        }
    }
}
