import DuesCore
import DuesFeatures
import SwiftUI

/// 아이폰의 구독 목록. 상세 화면은 위에 겹쳐 띄워서, 닫으면 보던 자리로 돌아온다.
struct ListSheet: View {
    @Environment(AppModel.self) private var model
    @Binding var sheet: Sheet?
    @State private var column = SubscriptionColumn.next
    @State private var isDescending = false
    @State private var opened: Sheet?

    var body: some View {
        @Bindable var table = model.table
        let rows = table.rows(sortedBy: column, isDescending: isDescending)
        VStack(spacing: 0) {
            bar(table.summary)
            KindChips().padding(.horizontal, 16).padding(.bottom, 10)
            if rows.isEmpty {
                Text(table.emptyText).fontWeight(.semibold).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(rows) { row in
                            Button {
                                opened = .detail(row.id)
                            } label: {
                                ListRow(row: row)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollDismissesKeyboard(.immediately)
                .fadingScroll()
            }
            SearchField(prompt: .tableSearchPrompt, text: $table.query)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
        }
        .sheets($opened)
    }

    private func bar(_ summary: SubscriptionTableModel.Summary) -> some View {
        SheetBar(
            title: Text(.commonSubscriptionCount(summary.count)),
            subtitle: Text(.tableMonthlyAmount(model.text(summary.monthlyEquivalent.money)))
        ) {
            Menu(.tableSort, systemImage: "arrow.up.arrow.down") {
                Picker(.tableSort, selection: $column) {
                    ForEach(SubscriptionColumn.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.inline)
                Toggle(.tableDescending, isOn: $isDescending)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(CircleButtonStyle())
        } trailing: {
            CircleButton.close { sheet = nil }
        }
    }
}

private struct ListRow: View {
    @Environment(AppModel.self) private var model
    let row: SubscriptionItem

    var body: some View {
        HStack(spacing: 12) {
            ServiceIconView(icon: row.subscription.icon, name: row.name, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(row.name).fontWeight(.semibold).lineLimit(1)
                    if row.phase != .active { PhaseBadge(phase: row.phase) }
                }
                Text(row.next?.shortText ?? String(localized: .tableNoNextPayment)).modifier(
                    Caption())
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(model.text(row.price)).fontWeight(.semibold).fontDesign(.rounded).lineLimit(1)
                HStack(spacing: 7) {
                    Text(row.cycle)
                    if let next = row.next { Text(next.relativeText(from: model.today)) }
                }
                .modifier(Caption())
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 62)
        .panelBackground(radius: 16)
        .contentShape(.rect)
        .opacity(row.phase == .active || row.phase == .trial ? 1 : 0.6)
        .accessibilityElement(children: .combine)
    }

    private struct Caption: ViewModifier {
        func body(content: Content) -> some View {
            content.font(.footnote).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}
