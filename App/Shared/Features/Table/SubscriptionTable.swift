import DuesCore
import DuesFeatures
import SwiftUI

struct SubscriptionTable: View {
    @Environment(AppModel.self) private var model
    @State private var selection: UUID?
    @State private var column = SubscriptionColumn.next
    @State private var isDescending = false
    @State private var deleting: SubscriptionItem?
    @FocusState private var isFocused: Bool

    var body: some View {
        let rows = model.table.rows(sortedBy: column, isDescending: isDescending)
        VStack(spacing: 0) {
            if !model.visibleSubscriptions.isEmpty { KindChips().padding(.top, 8) }
            if rows.isEmpty {
                empty
            } else {
                header
                list(rows)
            }
            if !model.visibleSubscriptions.isEmpty { footer }
        }
        .padding(.horizontal, Metrics.tablePadding)
        .confirmationDialog(
            .subscriptionsDeleteTitle(deleting?.name ?? ""),
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
        ) {
            Button(.subscriptionsDeleteConfirm, role: .destructive) {
                if let id = deleting?.id { model.perform { try $0.delete(id) } }
            }
            Button(.commonCancel, role: .cancel) {}
        } message: {
            Text(.subscriptionsDeleteNote)
        }
    }

    private var header: some View {
        HStack(spacing: SubscriptionColumn.spacing) {
            ForEach(SubscriptionColumn.allCases, id: \.self) { item in
                Button {
                    isDescending = column == item && !isDescending
                    column = item
                } label: {
                    HStack(spacing: 3) {
                        Text(item.title)
                        if column == item {
                            Image(systemName: isDescending ? "chevron.down" : "chevron.up")
                                .font(.system(size: 8, weight: .bold))
                        }
                    }
                    .foregroundStyle(column == item ? .primary : .secondary)
                    .frame(maxWidth: .infinity, alignment: item.alignment)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .column(item)
                .help(.tableSortBy(String(localized: item.title)))
                .accessibilityAddTraits(column == item ? .isSelected : [])
            }
        }
        .font(.tableHeader)
        .padding(.horizontal, 14)
        .frame(height: 28)
        .padding(.top, 4)
    }

    private func list(_ rows: [SubscriptionItem]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Metrics.tableSpacing) {
                    ForEach(rows) { row in
                        SubscriptionRow(row: row, isSelected: selection == row.id) {
                            selection = row.id
                            model.navigation.sheet = .detail(row.id)
                        }
                        .contextMenu {
                            Button(.tableViewDetails) { model.navigation.sheet = .detail(row.id) }
                            Button(.tableEditMenu) { model.navigation.sheet = .edit(row.id) }
                            Divider()
                            Button(.tableDeleteMenu, role: .destructive) { deleting = row }
                        }
                    }
                }
            }
            .fadingScroll()
            .clipShape(.rect(cornerRadius: Metrics.tableRadius))
            .focusable()
            .focusEffectDisabled()
            .focused($isFocused)
            .onAppear { isFocused = !model.navigation.isSearching }
            .onKeyPress(.upArrow) { move(-1, rows, proxy) }
            .onKeyPress(.downArrow) { move(1, rows, proxy) }
            .onKeyPress(.return) {
                guard let selection else { return .ignored }
                model.navigation.sheet = .detail(selection)
                return .handled
            }
            #if os(macOS)
                .onDeleteCommand { deleting = rows.first { $0.id == selection } }
            #endif
        }
    }

    private func move(_ step: Int, _ rows: [SubscriptionItem], _ proxy: ScrollViewProxy)
        -> KeyPress.Result
    {
        let current = rows.firstIndex { $0.id == selection }
        let next = current.map { $0 + step } ?? (step > 0 ? 0 : rows.count - 1)
        guard rows.indices.contains(next) else { return .handled }
        selection = rows[next].id
        // 고른 줄이 흐린 가장자리에 걸리지 않게 그 다음 줄까지 보이게 한다.
        proxy.scrollTo(rows[min(max(next + step, 0), rows.count - 1)].id)
        return .handled
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Text(model.table.emptyText)
                .font(.panel.weight(.semibold))
            if !model.table.isFiltered {
                Button(.subscriptionsAdd, systemImage: "plus") {
                    model.navigation.sheet = .presets(startDay: nil)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        let summary = model.table.summary
        let monthly = summary.monthlyEquivalent
        return HStack {
            HStack(spacing: 10) {
                Text(.commonSubscriptionCount(summary.count))
                Text(.tableActiveCount(summary.activeCount))
            }
            Spacer()
            if !monthly.missingRates.isEmpty { MissingRatesLabel(total: monthly) }
            HStack(spacing: 5) {
                Text(.tableMonthly)
                Text(model.text(monthly.money)).bold().fontDesign(.rounded)
                    .foregroundStyle(.primary)
            }
        }
        .font(.panelNote)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .frame(height: 38)
    }
}
