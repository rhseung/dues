import DuesData
import SwiftUI

struct TopBar: View {
    static let height: CGFloat = 44

    @Environment(AppModel.self) private var model
    @Environment(\.isWide) private var isWide

    var body: some View {
        let navigation = model.navigation
        HStack(spacing: isWide ? 6 : 0) {
            ListMenu()
            if isWide, navigation.mode == .stats { YearMenu(isPlain: true).padding(.leading, 16) }
            Spacer()
            if isWide, navigation.mode == .table { tableTools(navigation) }
            HStack(spacing: 0) {
                if isWide {
                    mode(.calendar, .calendarTitle, "calendar")
                    mode(.table, .tableTitle, "list.bullet")
                    mode(.stats, .statsTitle, "chart.bar")
                } else {
                    icon(.tableListAndSearch, "list.bullet") { navigation.sheet = .list }
                    icon(.statsTitle, "chart.bar") { navigation.showsStats = true }
                }
                icon(.settingsTitle, "gearshape") { navigation.sheet = .settings }
            }
            .padding(.horizontal, 6)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .frame(height: Self.height)
        .padding(.horizontal, isWide ? Metrics.tablePadding : 18)
    }

    @ViewBuilder private func tableTools(_ navigation: Navigation) -> some View {
        @Bindable var table = model.table
        SearchField(prompt: .tableSearchPrompt, text: $table.query, height: 38)
            .frame(maxWidth: 260)
        icon(.subscriptionsAdd, "plus") { navigation.sheet = .presets(startDay: nil) }
    }

    private func mode(_ mode: Navigation.Mode, _ label: LocalizedStringResource, _ symbol: String)
        -> some View
    {
        let isSelected = model.navigation.mode == mode
        return icon(label, symbol) { model.navigation.mode = mode }
            .background {
                if isSelected { Capsule().fill(Color.selectedMode).padding(.vertical, 5) }
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func icon(
        _ label: LocalizedStringResource, _ symbol: String, _ action: @escaping () -> Void
    ) -> some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 18))
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .buttonStyle(.plain)
    }
}

private struct ListMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let current =
            model.listFilter.flatMap(model.library.list).map { DefaultNames.shown($0.name) }
            ?? String(localized: .commonAll)
        Menu {
            Picker(.fieldList, selection: $model.listFilter) {
                Text(.commonAll).tag(UUID?.none)
                ForEach(model.library.lists) {
                    Text(DefaultNames.shown($0.name)).tag(Optional($0.id))
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 5) {
                Text(current).font(.body.weight(.semibold)).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .bold))
            }
            .frame(height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(.fieldList)
        .accessibilityValue(current)
    }
}
