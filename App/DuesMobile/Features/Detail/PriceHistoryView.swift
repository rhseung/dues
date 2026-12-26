import DuesData
import SwiftUI

struct PriceHistoryView: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?
    @State private var isAdding = false

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(
                title: "가격 기록", subtitle: "\(subscription.name)  \(subscription.cycle.label)"
            ) {
                CircleButton(label: "뒤로", symbol: "chevron.left") {
                    sheet = .detail(subscription.id)
                }
            } trailing: {
                CircleButton(label: "가격 변경 추가", symbol: "plus") { isAdding = true }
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
                            Button("지우기", systemImage: "trash", role: .destructive) {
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
                Text("변경을 왼쪽으로 밀면 지울 수 있어요.")
            }
        }
    }

    private var addForm: some View {
        VStack(spacing: 0) {
            SheetBar(title: "가격 변경 추가") {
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
