import DuesData
import SwiftUI

struct SubscriptionTable: View {
    @Environment(AppModel.self) private var model
    @State private var selection: UUID?
    @State private var order = [KeyPathComparator(\Row.nextSort)]
    @State private var deleting: Row?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        @Bindable var navigation = model.navigation
        let rows = rows
        VStack(spacing: 0) {
            table(rows)
                .overlay {
                    if rows.isEmpty {
                        if navigation.query.isEmpty {
                            ContentUnavailableView(
                                "구독이 없어요", systemImage: "calendar",
                                description: Text("⌘N으로 첫 구독을 추가하세요."))
                        } else {
                            ContentUnavailableView.search(text: navigation.query)
                        }
                    }
                }
            footer
        }
        .searchable(text: $navigation.query, prompt: "이름, 카테고리, 메모 검색")
        .searchFocused($isSearchFocused)
        .onChange(of: navigation.isSearching, initial: true) {
            guard navigation.isSearching else { return }
            isSearchFocused = true
            navigation.isSearching = false
        }
        .confirmationDialog(
            "\(deleting?.name ?? "") 구독을 지울까요?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
        ) {
            Button("영구 삭제", role: .destructive) {
                if let id = deleting?.id { model.perform { try $0.delete(id) } }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("지출 기록도 함께 사라지고 되돌릴 수 없어요.")
        }
    }

    private func table(_ rows: [Row]) -> some View {
        Table(rows, selection: $selection, sortOrder: $order) {
            TableColumn("이름", value: \.name) { row in
                HStack(spacing: 10) {
                    ServiceIconView(icon: row.subscription.icon, name: row.name, size: 24)
                    Text(row.name).fontWeight(.semibold)
                }
                .padding(.vertical, 6)
            }
            .width(min: 160, ideal: 200)
            TableColumn("금액", value: \.amountSort) { Text(model.text($0.price)).monospacedDigit() }
                .width(90)
                .alignment(.trailing)
            TableColumn("주기", value: \.cycle) { Text($0.cycle).foregroundStyle(.secondary) }
                .width(70)
            TableColumn("다음 결제", value: \.nextSort) { Text($0.next?.longText ?? "없음") }
                .width(130)
            TableColumn("카테고리", value: \.category) { row in
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: row.categoryColor)).frame(width: 7, height: 7)
                    Text(row.category).foregroundStyle(.secondary)
                }
            }
            .width(110)
            TableColumn("상태", value: \.phaseLabel) { PhaseBadge(phase: $0.phase) }.width(60)
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first, let row = rows.first(where: { $0.id == id }) {
                Button("자세히 보기") { model.navigation.sheet = .detail(id) }
                Button("편집…") { model.navigation.sheet = .edit(id) }
                Divider()
                Button("삭제…", role: .destructive) { deleting = row }
            }
        } primaryAction: { ids in
            if let id = ids.first { model.navigation.sheet = .detail(id) }
        }
        .onDeleteCommand { deleting = rows.first { $0.id == selection } }
    }

    private var footer: some View {
        let subscriptions = model.visibleSubscriptions
        let active = subscriptions.filter { $0.phase(on: model.today) == .active }.count
        let monthly = model.calculator.monthlyEquivalent(on: model.today)
        return HStack {
            Text("구독 \(subscriptions.count)개 · 활성 \(active)개")
            Spacer()
            if !monthly.missingRates.isEmpty { MissingRatesLabel(total: monthly) }
            Text("월 환산 \(Text(model.text(monthly.money)).bold().foregroundStyle(.primary))")
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
        .frame(height: 38)
    }

    nonisolated struct Row: Identifiable {
        let subscription: Subscription
        let price: Money
        let amountSort: Int64
        let next: CalendarDay?
        let category: String
        let categoryColor: String
        let phase: Subscription.Phase
        let phaseLabel: String
        let cycle: String
        var id: UUID { subscription.id }
        var name: String { subscription.name }
        /// 결제가 더 없는 구독은 맨 뒤로 보낸다.
        var nextSort: String { next?.iso ?? "9999" }
    }

    private var rows: [Row] {
        let calculator = model.calculator
        let query = model.navigation.query
        return model.visibleSubscriptions.map { subscription in
            let price = subscription.prices.price(on: model.today)
            let phase = subscription.phase(on: model.today)
            let category = model.library.category(subscription.categoryID)
            return Row(
                subscription: subscription, price: price,
                amountSort: calculator.rates.convert(price, to: calculator.currency)?.minorUnits
                    ?? 0,
                next: subscription.nextCharge(from: model.today)?.day,
                category: category?.name ?? "없음", categoryColor: category?.colorHex ?? "8E8E93",
                phase: phase, phaseLabel: phase.label, cycle: subscription.cycle.label)
        }
        .filter { row in
            query.isEmpty
                || [row.name, row.category, row.subscription.notes].contains {
                    $0.localizedStandardContains(query)
                }
        }
        .sorted(using: order)
    }
}

struct PhaseBadge: View {
    let phase: Subscription.Phase

    var body: some View {
        Text(phase.label)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(foreground.opacity(0.15), in: .rect(cornerRadius: 7))
    }

    private var foreground: Color {
        switch phase {
        case .active: Color(light: "2F7A2B", dark: "7FCF83")
        case .trial: Color(light: "5B4BD6", dark: "B3A8FF")
        case .ended, .canceled, .archived: .secondary
        }
    }
}
