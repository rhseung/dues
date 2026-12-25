import DuesData
import SwiftUI

struct PaymentMethodSettings: View {
    /// 위쪽에 도구 막대가 있으면 막대가 이미 흐리게 한다.
    var fadingEdges = Edge.Set.bottom
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 없거나 지운 카드면 첫 카드를 고른 것으로 본다.
    @State private var selected: UUID?
    @State private var draft: PaymentMethod?
    @State private var removing: PaymentMethod?
    /// 스크롤하지 않고 모든 카드를 보여 주는 데 필요한 높이.
    @State private var gridHeight = CGFloat.infinity
    @State private var pageHeight = CGFloat.infinity
    @FocusState private var focus: Field?

    private static let edge: CGFloat = 20

    private enum Field { case name, last4 }

    var body: some View {
        let methods = methods
        let current = methods.first { $0.id == selected } ?? methods.first
        VStack(spacing: 0) {
            if let current {
                ScrollViewReader { proxy in
                    grid(methods, current: current.id, proxy: proxy)
                }
                form(current)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            } else {
                Text("+를 눌러 결제 수단을 추가하세요.").foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 240)
            }
        }
        // `minHeight`가 없으면 넘친 높이가 위아래로 나뉘어 카드가 도구 막대 밑으로 들어간다.
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { pageHeight = $0 }
        .pageActions {
            Button("결제 수단 추가", systemImage: "plus", action: add).help("결제 수단 추가")
            Button("지우기", systemImage: "trash") {
                guard let current else { return }
                if count(current.id) == 0 { remove(current.id) } else { removing = current }
            }
            .help("지우기")
            .disabled(methods.isEmpty)
        }
        .removalDialog($removing, count: count, remove: remove)
        .onChange(of: focus) { if focus == nil { commit() } }
        .onDisappear(perform: commit)
    }

    /// 카드가 많으면 카드만 스크롤된다. 편집 칸은 늘 보여야 고른 카드를 바로 고칠 수 있다.
    private func grid(
        _ methods: [PaymentMethod], current: UUID, proxy: ScrollViewProxy
    ) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(methods) { method in
                    card(method, isSelected: method.id == current)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .padding(.horizontal, Self.edge)
            .onGeometryChange(for: CGFloat.self, of: \.size.height) {
                gridHeight = $0 + Self.edge * 2
            }
        }
        // `padding`으로 띄우면 `scrollTo`가 여백을 빼고 맞춰서 고른 카드가 흐려지는 가장자리에 걸린다.
        .contentMargins(.vertical, Self.edge, for: .scrollContent)
        .frame(minHeight: minGridHeight, maxHeight: gridHeight)
        .fadingScroll(fadingEdges)
        // 새 카드가 생기거나 키보드가 올라와 자리가 줄어도 고른 카드는 보인다.
        .onChange(of: current) { withAnimation(animation) { proxy.scrollTo(current) } }
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { _ in proxy.scrollTo(current) }
    }

    /// 키보드가 올라와 자리가 모자라면 이름과 끝 네 자리 칸을 먼저 남기고, 그다음으로 카드 한 줄을 남긴다.
    /// 편집 칸의 나머지는 키보드에 가린다.
    private var minGridHeight: CGFloat {
        min(gridHeight, 150, max(pageHeight - 110, 0))
    }

    private func card(_ method: PaymentMethod, isSelected: Bool) -> some View {
        let current = subscriptions(method.id).filter {
            [.active, .trial].contains($0.phase(on: model.today))
        }
        let total = model.calculator(for: current).monthlyEquivalent(on: model.today).money
        return PaymentCard(
            method: method, subscriptions: current,
            amount: total.minorUnits > 0 ? model.text(total) : nil, isSelected: isSelected
        ) { select(method.id) }
    }

    private func form(_ method: PaymentMethod) -> some View {
        let current = Binding(get: { draft ?? method }, set: { draft = $0 })
        let names = subscriptions(method.id).map(\.name).joined(separator: ", ")
        return GroupPanel(fill: .settingsPanel, border: .clear) {
            PanelRow(label: "이름") {
                TextField("이름", text: current.name, prompt: Text(method.name))
                    .focused($focus, equals: .name)
            }
            PanelRow(label: "끝 네 자리") {
                TextField("끝 네 자리", text: current.lastDigits, prompt: Text("없음"))
                    .fontDesign(.rounded).monospacedDigit()
                    // 저장된 카드로 전체 번호가 채워져도 끝 네 자리만 남긴다.
                    .textContentType(.creditCardNumber)
                    .amountKeyboard()
                    .focused($focus, equals: .last4)
            }
            // 칩이 글자보다 커서 줄이 다른 줄보다 높아지지 않게 여백 쪽으로 넘긴다.
            PanelRow(label: "색") {
                HStack(spacing: Metrics.chipSpacing) {
                    ForEach(PaymentMethod.colors, id: \.self) { hex in
                        ColorChip(
                            name: Self.colorNames[hex] ?? hex, hex: hex,
                            isSelected: method.colorHex == hex
                        ) {
                            current.wrappedValue.colorHex = hex
                            commit()
                        }
                    }
                }
                .padding(.vertical, -4)
            }
            PanelRow(label: "무늬") {
                HStack(spacing: 8) {
                    ForEach(PaymentMethod.Pattern.allCases, id: \.self) { pattern in
                        PatternChip(
                            pattern: pattern, colorHex: method.colorHex,
                            isSelected: method.pattern == pattern
                        ) {
                            current.wrappedValue.pattern = pattern
                            commit()
                        }
                    }
                }
                .padding(.vertical, -4)
            }
            PanelRow(label: "구독") {
                Text(names.isEmpty ? "없음" : names).lineLimit(1).truncationMode(.tail)
            }
        }
        .textFieldStyle(.plain)
        .multilineTextAlignment(.trailing)
        .onSubmit(commit)
    }

    // MARK: - 읽기

    /// 고치는 중인 값도 카드에 바로 보인다.
    private var methods: [PaymentMethod] {
        model.library.paymentMethods.map { $0.id == draft?.id ? edited(from: $0) : $0 }
    }

    /// 고치는 중인 값. 이름을 비웠으면 저장한 이름을 쓴다.
    private func edited(from saved: PaymentMethod) -> PaymentMethod {
        guard var edited = draft else { return saved }
        if edited.name.trimmingCharacters(in: .whitespaces).isEmpty { edited.name = saved.name }
        return edited
    }

    private func subscriptions(_ id: UUID) -> [Subscription] {
        model.library.subscriptions.filter { $0.paymentMethodID == id }
    }

    private func count(_ id: UUID) -> Int { subscriptions(id).count }

    // MARK: - 바꾸기

    private func select(_ id: UUID) {
        commit()
        focus = nil
        selected = id
    }

    private func add() {
        commit()
        let order = (model.library.paymentMethods.map(\.order).max() ?? 0) + 1
        let method = PaymentMethod(id: UUID(), name: "새 결제 수단", last4: nil, order: order)
        focus = nil
        withAnimation(animation) {
            selected = method.id
            model.perform { try $0.save(method) }
        } completion: {
            // 그사이 다른 카드를 골랐으면 그 카드의 양식을 덮어쓰지 않는다.
            guard selected == method.id else { return }
            // 이름을 바로 쓸 수 있게 칸을 비운다. 쓰지 않으면 저장한 이름이 남는다.
            var blank = method
            blank.name = ""
            draft = blank
            // 카드가 늘어나는 중에 포커스를 주면 iPhone에서 이름 칸이 키보드에 가린다.
            focus = .name
        }
    }

    private func remove(_ id: UUID) {
        draft = nil
        let ids = methods.map(\.id)
        let index = ids.firstIndex(of: id) ?? 0
        withAnimation(animation) {
            selected = index > 0 ? ids[index - 1] : ids.dropFirst().first
            _ = model.perform { try $0.removePaymentMethod(id) }
        }
    }

    private func commit() {
        let saved = model.library.paymentMethods.first { $0.id == draft?.id }
        let edited = saved.map(edited)
        draft = nil
        if let edited, edited != saved { model.perform { try $0.save(edited) } }
    }

    private var animation: Animation? { reduceMotion ? nil : .smooth(duration: 0.3) }

    private static let colorNames = [
        "22335C": "남색", "1D6B4E": "초록", "A8432C": "벽돌", "5A49B8": "보라", "1A66B8": "파랑",
        "1F1F22": "검정", "E6D6B4": "모래", "D5D9DF": "은색",
    ]
}

private struct PatternChip: View {
    let pattern: PaymentMethod.Pattern
    let colorHex: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PaymentCardFace(colorHex: colorHex, pattern: pattern, isPreview: true)
                .aspectRatio(
                    PaymentCardFace.size.width / PaymentCardFace.size.height, contentMode: .fit
                )
                .clipShape(.rect(cornerRadius: 5))
                .padding(3)
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(
                            Color.accentColor, lineWidth: 2)
                    }
                }
                .frame(height: Metrics.swatch * 0.95)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(pattern.label)
        .accessibilityLabel(pattern.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension PaymentMethod {
    /// 숫자가 아닌 글자는 버리고 끝 네 자리만 남긴다.
    fileprivate var lastDigits: String {
        get { last4 ?? "" }
        set {
            let digits = newValue.filter { ("0"..."9").contains($0) }.suffix(4)
            last4 = digits.isEmpty ? nil : String(digits)
        }
    }
}
