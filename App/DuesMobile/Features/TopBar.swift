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
                    mode(.calendar, "캘린더", "calendar")
                    mode(.table, "표", "list.bullet")
                    mode(.stats, "통계", "chart.bar")
                } else {
                    icon("목록과 검색", "list.bullet") { navigation.sheet = .list }
                    icon("통계", "chart.bar") { navigation.showsStats = true }
                }
                icon("설정", "gearshape") { navigation.sheet = .settings }
            }
            .padding(.horizontal, 6)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .frame(height: Self.height)
        .padding(.horizontal, isWide ? Metrics.tablePadding : 18)
    }

    @ViewBuilder private func tableTools(_ navigation: Navigation) -> some View {
        @Bindable var navigation = navigation
        SearchField(prompt: "이름, 카테고리, 메모", text: $navigation.query, height: 38)
            .frame(maxWidth: 260)
        icon("구독 추가", "plus") { navigation.sheet = .presets(startDay: nil) }
    }

    private func mode(_ mode: Navigation.Mode, _ label: String, _ symbol: String) -> some View {
        let isSelected = model.navigation.mode == mode
        return icon(label, symbol, isSelected ? .primary : .secondary) {
            model.navigation.mode = mode
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func icon(
        _ label: String, _ symbol: String, _ style: HierarchicalShapeStyle = .secondary,
        _ action: @escaping () -> Void
    ) -> some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 18))
            .foregroundStyle(style)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .buttonStyle(.plain)
    }
}

private struct ListMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        let current = model.listFilter.flatMap(model.library.list)?.name ?? "전체"
        Menu {
            Picker("목록", selection: $model.listFilter) {
                Text("전체").tag(UUID?.none)
                ForEach(model.library.lists) { Text($0.name).tag(Optional($0.id)) }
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
        .accessibilityLabel("목록")
        .accessibilityValue(current)
    }
}
