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
            .background { MainWindowWidth(base: navigation.mode.baseWidth, settings: settings) }
            .toolbar { MainToolbar() }
            .sheet(item: $navigation.sheet) { SheetContent(current: $0, sheet: $navigation.sheet) }
            #if DEBUG
                .onAppear { DebugScreen.open(in: model) }
            #endif
    }

    @ViewBuilder private var content: some View {
        @Bindable var navigation = model.navigation
        let width = navigation.mode.baseWidth
        Group {
            switch navigation.mode {
            case .calendar: CalendarView(month: $navigation.month, sheet: $navigation.sheet)
            case .table: SubscriptionTable()
            case .stats: StatsView()
            }
        }
        .frame(
            minWidth: width, maxWidth: width + MainWindow.growth.width,
            minHeight: MainWindow.baseHeight,
            maxHeight: MainWindow.baseHeight + MainWindow.growth.height)
    }
}
