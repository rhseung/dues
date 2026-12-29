import DuesCore
import SwiftUI

struct PriceHistoryView: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?
    @State private var isAdding = false

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(
                title: Text(.detailPriceHistory),
                subtitle: Text(
                    verbatim: "\(subscription.name)  \(String(localized: subscription.cycle.label))"
                )
            ) {
                CircleButton(label: .commonBack, symbol: "chevron.left") {
                    sheet = .detail(subscription.id)
                }
            } trailing: {
                CircleButton(label: .pricesAdd, symbol: "plus") { isAdding = true }
            }
            List {
                Section {
                    PriceChart(subscription: subscription)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                history
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(10)
            .contentMargins(.top, 0, for: .scrollContent)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .fadingScroll()
        }
        .sheet(isPresented: $isAdding) { addForm }
    }

    private var history: some View {
        Section {
            ForEach(PriceTrend(subscription, on: model.today).entries.reversed()) { entry in
                PriceEntryRow(entry: entry)
                    .frame(minHeight: 42)
                    .swipeActions {
                        if entry.previous != nil {
                            Button(.commonDelete, systemImage: "trash", role: .destructive) {
                                model.perform {
                                    try $0.removePriceChange(subscription.id, on: entry.day)
                                }
                            }
                        }
                    }
            }
            .listRowBackground(Color.group)
        } footer: {
            if !subscription.prices.changes.isEmpty {
                Text(.pricesDeleteHint)
            }
        }
    }

    private var addForm: some View {
        VStack(spacing: 0) {
            SheetBar(title: Text(.pricesAdd)) {
                EmptyView()
            } trailing: {
                CircleButton.close { isAdding = false }
            }
            PriceChangeForm(
                .init(subscription, in: model.workspace), isPresented: $isAdding
            )
            .settingsForm()
            .contentMargins(.top, 0, for: .scrollContent)
        }
        .presentationDetents([.height(280)])
    }
}
