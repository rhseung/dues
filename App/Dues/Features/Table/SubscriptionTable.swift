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
            header
            if rows.isEmpty { empty } else { list(rows) }
            footer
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
            .scrollIndicators(.never)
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
        proxy.scrollTo(rows[next].id)
        return .handled
    }

    private var empty: some View {
        let query = model.navigation.query
        return VStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { _ in
                RoundedRectangle(cornerRadius: DayCell.radius).fill(Color.cell.opacity(0.45))
                    .frame(height: SubscriptionRow.height)
            }
        }
        .accessibilityHidden(true)
        .overlay {
            VStack(spacing: 12) {
                Text(query.isEmpty ? "구독이 없어요" : "\"\(query)\" 검색 결과가 없어요")
                    .font(.system(size: 15, weight: .semibold))
                if query.isEmpty {
                    Button("구독 추가", systemImage: "plus") {
                        model.navigation.sheet = .presets(startDay: nil)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .clipped()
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
        let rows = model.visibleSubscriptions.map { subscription in
            let price = subscription.prices.price(on: model.today)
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

extension View {
    @ViewBuilder
    fileprivate func column(_ column: SubscriptionTable.Column) -> some View {
        if let width = column.width {
            frame(width: width, alignment: column.alignment)
        } else {
            frame(maxWidth: .infinity, alignment: column.alignment)
        }
    }
}

private struct SubscriptionRow: View {
    static let height: CGFloat = 44

    @Environment(AppModel.self) private var model
    let row: SubscriptionTable.Row
    let isSelected: Bool
    let open: () -> Void
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: DayCell.radius)
        Button(action: open) {
            HStack(spacing: SubscriptionTable.Column.spacing) {
                HStack(spacing: 10) {
                    ServiceIconView(icon: row.subscription.icon, name: row.name, size: 26)
                    Text(row.name).fontWeight(.semibold).lineLimit(1)
                }
                .column(.name)
                Text(model.text(row.price)).fontWeight(.medium).monospacedDigit().column(.amount)
                Text(row.cycle).foregroundStyle(.secondary).column(.cycle)
                Text(row.next?.longText ?? "없음")
                    .foregroundStyle(row.next == nil ? .secondary : .primary)
                    .column(.next)
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: row.categoryColor)).frame(width: 7, height: 7)
                    Text(row.category).foregroundStyle(.secondary).lineLimit(1)
                }
                .column(.category)
                PhaseBadge(phase: row.phase).column(.phase)
            }
            .font(.system(size: 13))
            .opacity(row.phase == .active || row.phase == .trial ? 1 : 0.6)
            .padding(.horizontal, 14)
            .frame(height: Self.height)
            .background(Color.cell, in: shape)
            .overlay { if isHovered { shape.fill(.primary.opacity(0.06)) } }
            .overlay {
                if isSelected { shape.strokeBorder(.primary.opacity(0.6), lineWidth: 2) }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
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
