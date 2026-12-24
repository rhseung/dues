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
        ToolbarItem(placement: .navigation) {
            Picker("목록", selection: $model.listFilter) {
                Text("전체").tag(UUID?.none)
                ForEach(model.library.lists) { Text($0.name).tag(Optional($0.id)) }
            }
            .pickerStyle(.menu)
            .help("목록 바꾸기")
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarSpacer(.flexible)
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 4) {
                if model.navigation.mode == .table {
                    Button("구독 추가", systemImage: "plus") {
                        model.navigation.sheet = .presets(startDay: nil)
                    }
                    .help("구독 추가")
                }
                mode(.calendar, "캘린더", "calendar")
                mode(.table, "표", "list.bullet")
                mode(.stats, "통계", "chart.bar")
                SettingsLink { Label("설정", systemImage: "gearshape") }.help("설정")
            }
            .buttonStyle(ToolbarIconStyle())
        }
        .sharedBackgroundVisibility(.hidden)
    }

    private func mode(_ mode: Navigation.Mode, _ label: String, _ symbol: String) -> some View {
        let isSelected = model.navigation.mode == mode
        return Button(label, systemImage: symbol) { model.navigation.mode = mode }
            .foregroundStyle(isSelected ? .primary : .secondary)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .help(label)
    }
}

private struct ToolbarIconStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 15, weight: .medium))
            .frame(width: 30, height: 30)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
