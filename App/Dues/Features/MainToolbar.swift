import DuesData
import DuesFeatures
import SwiftUI

struct MainToolbar: ToolbarContent {
    @Environment(AppModel.self) private var model

    var body: some ToolbarContent {
        @Bindable var model = model
        ToolbarItem(placement: .navigation) {
            Picker(.fieldList, selection: $model.listFilter) {
                Text(.commonAll).tag(UUID?.none)
                ForEach(model.library.lists) {
                    Text(DefaultNames.shown($0.name)).tag(Optional($0.id))
                }
            }
            .pickerStyle(.menu)
            .help(.listsSwitch)
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarSpacer(.flexible)
        if model.navigation.mode == .table {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 4) {
                    SearchField(navigation: model.navigation, table: model.table)
                    Button(.subscriptionsAdd, systemImage: "plus") {
                        model.navigation.sheet = .presets(startDay: nil)
                    }
                    .help(.subscriptionsAdd)
                }
                .buttonStyle(ToolbarIconStyle())
            }
            .sharedBackgroundVisibility(.hidden)
        }
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 2) {
                mode(.calendar, .calendarTitle, "calendar")
                mode(.table, .tableTitle, "list.bullet")
                mode(.stats, .statsTitle, "chart.bar")
                SettingsLink { Label(.settingsTitle, systemImage: "gearshape") }.help(
                    .settingsTitle)
            }
            .buttonStyle(ToolbarIconStyle())
            .padding(.horizontal, 4)
        }
    }

    private func mode(_ mode: Navigation.Mode, _ label: LocalizedStringResource, _ symbol: String)
        -> some View
    {
        let isSelected = model.navigation.mode == mode
        return Button(label, systemImage: symbol) { model.navigation.mode = mode }
            .background(isSelected ? Color.selectedMode : .clear, in: .capsule)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .help(label)
    }
}

private struct SearchField: View {
    let navigation: Navigation
    @Bindable var table: SubscriptionTableModel
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(.tableSearchPrompt, text: $table.query)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .accessibilityLabel(.tableSearch)
                .onKeyPress(.escape) {
                    table.query = ""
                    isFocused = false
                    return .handled
                }
            if !table.query.isEmpty {
                Button(.tableClearSearch, systemImage: "xmark.circle.fill") { table.query = "" }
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
