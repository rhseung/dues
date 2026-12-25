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
                    TopBar()
                    wideContent
                }
            } else {
                NavigationStack {
                    phoneContent.navigationDestination(
                        item: $navigation.page, destination: page)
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
        case .calendar: CalendarView()
        case .table: SubscriptionTable()
        case .stats: StatsView()
        }
    }

    private var phoneContent: some View {
        VStack(spacing: 0) {
            TopBar()
            CalendarView()
        }
        .background(Color.window)
        .navigationTitle(Device.mainScreen)
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private func page(_ page: Navigation.Page) -> some View {
        Group {
            switch page {
            case .list: ListPage()
            case .stats: StatsPage()
            case .settings: SettingsPage()
            }
        }
        .font(.panel)
        .background(Color.sheet)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension Navigation {
    /// 아이패드 창의 너비가 바뀌면 보던 화면을 새 배치에서 이어서 보여 준다.
    fileprivate func move(toWide isWide: Bool) {
        if isWide {
            switch page {
            case .list: mode = .table
            case .stats: mode = .stats
            case .settings: sheet = .settings
            case nil: break
            }
            page = nil
        } else if sheet == .settings {
            sheet = nil
            page = .settings
        } else {
            page = mode == .table ? .list : mode == .stats ? .stats : nil
            mode = .calendar
        }
    }
}
