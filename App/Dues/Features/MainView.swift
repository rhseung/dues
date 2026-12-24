import DuesData
import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings

    var body: some View {
        #if DEBUG
            if let screen = DebugScreen.window { screen } else { root }
        #else
            root
        #endif
    }

    @ViewBuilder private var root: some View {
        if settings.hasOnboarded { main } else { OnboardingView() }
    }

    private var main: some View {
        @Bindable var model = model
        @Bindable var navigation = model.navigation
        return
            content
            .toolbar { MainToolbar() }
            .sheet(item: $navigation.sheet) { SheetContent(current: $0, sheet: $navigation.sheet) }
            #if DEBUG
                .onAppear { DebugScreen.open(in: model) }
            #endif
    }

    @ViewBuilder private var content: some View {
        @Bindable var navigation = model.navigation
        switch navigation.mode {
        case .calendar:
            CalendarView(month: $navigation.month, sheet: $navigation.sheet)
                .frame(width: 616, height: 426)
        case .table:
            SubscriptionTable()
                .frame(width: 760, height: 426)
        case .stats:
            StatsView()
                .frame(width: 616, height: 426)
        }
    }
}

struct MainToolbar: ToolbarContent {
    @Environment(AppModel.self) private var model

    var body: some ToolbarContent {
        @Bindable var model = model
        @Bindable var navigation = model.navigation
        ToolbarItem(placement: .navigation) {
            Picker("목록", selection: $model.listFilter) {
                Text("전체").tag(UUID?.none)
                ForEach(model.library.lists) { Text($0.name).tag(Optional($0.id)) }
            }
            .pickerStyle(.menu)
            .help("목록 바꾸기")
        }
        ToolbarItem(placement: .principal) {
            Picker("보기", selection: $navigation.mode) {
                Text("캘린더").tag(Navigation.Mode.calendar)
                Text("표").tag(Navigation.Mode.table)
                Text("통계").tag(Navigation.Mode.stats)
            }
            .pickerStyle(.segmented)
        }
        if navigation.mode == .table {
            ToolbarItem(placement: .primaryAction) {
                Button("구독 추가", systemImage: "plus") {
                    navigation.sheet = .presets(startDay: nil)
                }
                .help("구독 추가")
            }
        }
        ToolbarItem(placement: .primaryAction) {
            SettingsLink { Label("설정", systemImage: "gearshape") }.help("설정")
        }
    }
}
