import DuesData
import SwiftUI

struct SubscriptionTable: View {
    @Environment(AppModel.self) private var model
    @State private var selection: UUID?
    @State private var column = Column.next
    @State private var isDescending = false
    @State private var deleting: Row?
    @FocusState private var isFocused: Bool

    var body: some View {
        let rows = rows
        VStack(spacing: 0) {
            if !model.visibleSubscriptions.isEmpty { kinds }
            if rows.isEmpty {
                empty
            } else {
                header
                list(rows)
            }
            if !model.visibleSubscriptions.isEmpty { footer }
        }
        .padding(.horizontal, 20)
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

    private var kinds: some View {
        HStack(spacing: 4) {
            chip("전체", nil)
            ForEach(SubscriptionKind.allCases, id: \.self) { chip($0.label, $0) }
            Spacer()
        }
        .padding(.top, 8)
    }

    private func chip(_ title: String, _ kind: SubscriptionKind?) -> some View {
        FilterChip(title: title, isSelected: model.navigation.kind == kind) {
            model.navigation.kind = kind
        }
    }

    /// 고른 목록과 종류에 드는 구독. 검색어는 여기서 거르지 않는다.
    private var subscriptions: [Subscription] {
        guard let kind = model.navigation.kind else { return model.visibleSubscriptions }
        let base = model.library.preferences.baseCurrency
        return model.visibleSubscriptions.filter {
            kind.includes($0, on: model.today, base: base)
        }
    }

    private var header: some View {
        HStack(spacing: Column.spacing) {
            ForEach(Column.allCases, id: \.self) { item in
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
                .help("\(item.title) 순으로 정렬")
                .accessibilityAddTraits(column == item ? .isSelected : [])
            }
        }
        .font(.system(size: 10.5, weight: .semibold))
        .padding(.horizontal, 14)
        .frame(height: 28)
        .padding(.top, 4)
    }

    private func list(_ rows: [Row]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(rows) { row in
                        SubscriptionRow(row: row, isSelected: selection == row.id) {
                            selection = row.id
                            model.navigation.sheet = .detail(row.id)
                        }
                        .contextMenu {
                            Button("자세히 보기") { model.navigation.sheet = .detail(row.id) }
                            Button("편집…") { model.navigation.sheet = .edit(row.id) }
                            Divider()
                            Button("삭제…", role: .destructive) { deleting = row }
                        }
                    }
                }
            }
            .fadingScroll()
            .clipShape(.rect(cornerRadius: DayCell.radius))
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
            .onDeleteCommand { deleting = rows.first { $0.id == selection } }
        }
    }

    private func move(_ step: Int, _ rows: [Row], _ proxy: ScrollViewProxy) -> KeyPress.Result {
        let current = rows.firstIndex { $0.id == selection }
        let next = current.map { $0 + step } ?? (step > 0 ? 0 : rows.count - 1)
        guard rows.indices.contains(next) else { return .handled }
        selection = rows[next].id
        // 고른 줄이 흐린 가장자리에 걸리지 않게 그 다음 줄까지 보이게 한다.
        proxy.scrollTo(rows[min(max(next + step, 0), rows.count - 1)].id)
        return .handled
    }

    private var empty: some View {
        let query = model.navigation.query
        let kind = model.navigation.kind
        let nothing = kind.map { "\($0.label)에 해당하는 구독이 없어요" } ?? "구독이 없어요"
        return VStack(spacing: 12) {
            Text(query.isEmpty ? nothing : "\"\(query)\" 검색 결과가 없어요")
                .font(.system(size: 15, weight: .semibold))
            if query.isEmpty, kind == nil {
                Button("구독 추가", systemImage: "plus") {
                    model.navigation.sheet = .presets(startDay: nil)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        let subscriptions = subscriptions
        let active = subscriptions.filter { $0.phase(on: model.today) == .active }.count
        let monthly = model.calculator(for: subscriptions).monthlyEquivalent(on: model.today)
        return HStack {
            HStack(spacing: 10) {
                Text("구독 \(subscriptions.count)개")
                Text("활성 \(active)개")
            }
            Spacer()
            if !monthly.missingRates.isEmpty { MissingRatesLabel(total: monthly) }
            let total = Text(model.text(monthly.money)).bold().fontDesign(.rounded)
            Text("월 환산 \(total.foregroundStyle(.primary))")
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .frame(height: 38)
    }

    struct Row: Identifiable {
        let subscription: Subscription
        let price: Money
        let amountSort: Int64
        let next: CalendarDay?
        let category: String
        let categoryColor: String
        let phase: Subscription.Phase
        var id: UUID { subscription.id }
        var name: String { subscription.name }
        var cycle: String { subscription.cycle.label }
    }

    private var rows: [Row] {
        let calculator = model.calculator
        let query = model.navigation.query
        let rows = subscriptions.map { subscription in
            let price = subscription.share(on: model.today)
            let category = model.library.category(subscription.categoryID)
            return Row(
                subscription: subscription, price: price,
                amountSort: calculator.rates.convert(price, to: calculator.currency)?.minorUnits
                    ?? 0,
                next: subscription.nextCharge(from: model.today)?.day,
                category: category?.name ?? "없음", categoryColor: category?.colorHex ?? "8E8E93",
                phase: subscription.phase(on: model.today))
        }
        .filter { row in
            query.isEmpty
                || [row.name, row.category, row.subscription.notes].contains {
                    $0.localizedStandardContains(query)
                }
        }
        .sorted(by: column.precedes)
        return isDescending ? rows.reversed() : rows
    }
}

extension SubscriptionTable {
    enum Column: CaseIterable {
        case name, amount, cycle, next, category, phase

        static let spacing: CGFloat = 16

        var title: String {
            switch self {
            case .name: "이름"
            case .amount: "금액"
            case .cycle: "주기"
            case .next: "다음 결제"
            case .category: "카테고리"
            case .phase: "상태"
            }
        }

        /// 이름 열은 남는 너비를 모두 쓴다.
        var width: CGFloat? {
            switch self {
            case .name: nil
            case .amount: 90
            case .cycle: 60
            case .next: 122
            case .category: 104
            case .phase: 52
            }
        }

        var alignment: Alignment { self == .amount ? .trailing : .leading }

        func precedes(_ a: Row, _ b: Row) -> Bool {
            switch self {
            case .name: a.name.localizedStandardCompare(b.name) == .orderedAscending
            case .amount: a.amountSort < b.amountSort
            case .cycle: a.cycle < b.cycle
            // 결제가 더 없는 구독은 맨 뒤로 보낸다.
            case .next: (a.next?.iso ?? "9999") < (b.next?.iso ?? "9999")
            case .category: a.category < b.category
            case .phase: a.phase.label < b.phase.label
            }
        }
    }
}
