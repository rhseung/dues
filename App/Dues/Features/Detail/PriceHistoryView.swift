import DuesData
import SwiftUI

struct PriceHistoryView: View {
    @Environment(AppModel.self) private var model
    let subscription: Subscription
    @Binding var sheet: Sheet?
    @State private var isAdding = false

    var body: some View {
        VStack(spacing: Spacing.between) {
            HStack(spacing: 10) {
                ServiceIconView(icon: subscription.icon, name: subscription.name, size: 34)
                VStack(alignment: .leading) {
                    Text("가격 기록").font(.system(size: 16, weight: .bold))
                    HStack(spacing: 8) {
                        Text(subscription.name).lineLimit(1)
                        Text(subscription.cycle.label)
                    }
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
            PriceChart(subscription: subscription)
            ScrollView {
                GroupPanel {
                    ForEach(PriceTrend(subscription, on: model.today).entries.reversed()) {
                        row($0)
                    }
                }
            }
            .fadingScroll()
            HStack(spacing: 8) {
                Button {
                    isAdding = true
                } label: {
                    Text("가격 변경 추가").frame(maxWidth: .infinity)
                }
                .popover(isPresented: $isAdding) {
                    PriceChangeForm(
                        .init(subscription, in: model.workspace), isPresented: $isAdding
                    )
                    .padding(Spacing.edge)
                    .frame(width: 260)
                }
                Button {
                    sheet = .detail(subscription.id)
                } label: {
                    Text("완료").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.cancelAction)
            }
            .controlSize(.large)
        }
        .font(.system(size: 13))
        .padding(Spacing.edge)
        .frame(width: 400, height: 470)
    }

    private func row(_ entry: PriceEntry) -> some View {
        HStack {
            PriceEntryRow(entry: entry)
            if entry.previous != nil {
                Button("이 변경 지우기", systemImage: "trash") {
                    model.perform { try $0.removePriceChange(subscription.id, on: entry.day) }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("이 변경 지우기")
            }
        }
        .tallPanelRow()
    }
}
