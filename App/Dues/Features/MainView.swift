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
        if model.navigation.mode == .table {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 4) {
                    SearchField(navigation: model.navigation)
                    Button("구독 추가", systemImage: "plus") {
                        model.navigation.sheet = .presets(startDay: nil)
                    }
                    .help("구독 추가")
                }
                .buttonStyle(ToolbarIconStyle())
            }
            .sharedBackgroundVisibility(.hidden)
        }
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 2) {
                mode(.calendar, "캘린더", "calendar")
                mode(.table, "표", "list.bullet")
                mode(.stats, "통계", "chart.bar")
                SettingsLink { Label("설정", systemImage: "gearshape") }.help("설정")
            }
            .buttonStyle(ToolbarIconStyle())
            .padding(.horizontal, 4)
        }
    }

    private func mode(_ mode: Navigation.Mode, _ label: String, _ symbol: String) -> some View {
        let isSelected = model.navigation.mode == mode
        return Button(label, systemImage: symbol) { model.navigation.mode = mode }
            .background(isSelected ? Color.selectedMode : .clear, in: .capsule)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .help(label)
    }
}

private struct SearchField: View {
    @Bindable var navigation: Navigation
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("이름, 카테고리, 메모", text: $navigation.query)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .accessibilityLabel("구독 검색")
                .onKeyPress(.escape) {
                    navigation.query = ""
                    isFocused = false
                    return .handled
                }
            if !navigation.query.isEmpty {
                Button("지우기", systemImage: "xmark.circle.fill") { navigation.query = "" }
                    .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
        .font(.system(size: 12))
        .padding(.horizontal, 10)
        .frame(width: 190, height: 28)
        .background(Color.field, in: .capsule)
        .padding(.trailing, 6)
        .onChange(of: navigation.isSearching, initial: true) {
            guard navigation.isSearching else { return }
            isFocused = true
            navigation.isSearching = false
        }
    }
}

private struct ToolbarIconStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 15, weight: .medium))
            .frame(width: 36, height: 28)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
