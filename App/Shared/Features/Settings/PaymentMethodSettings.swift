import DuesData
import SwiftUI

struct PaymentMethodSettings: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 최근에 고른 카드부터. 저장하지 않고, 없는 카드는 원래 순서로 뒤에 붙는다.
    @State private var recent: [UUID] = []
    @State private var draft: PaymentMethod?
    @State private var removing: PaymentMethod?
    @FocusState private var focus: Field?

    private enum Field { case name, last4 }

    var body: some View {
        let methods = methods
        ScrollView {
            VStack(spacing: 20) {
                if let front = methods.first {
                    PaymentCardDeck(ids: methods.map(\.id), select: select) { id in
                        if let method = methods.first(where: { $0.id == id }) { card(method) }
                    }
                    form(front)
                } else {
                    Text("+를 눌러 결제 수단을 추가하세요.").foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: PaymentCardDeck<EmptyView>.height)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 20)
        }
        .pageActions {
            Button("결제 수단 추가", systemImage: "plus", action: add).help("결제 수단 추가")
            Button("지우기", systemImage: "trash") {
                guard let front = methods.first else { return }
                if count(front.id) == 0 { remove(front.id) } else { removing = front }
            }
            .help("지우기")
            .disabled(methods.isEmpty)
        }
        .removalDialog($removing, count: count, remove: remove)
        .onChange(of: focus) { if focus == nil { commit() } }
        .onDisappear(perform: commit)
        // 색과 무늬 고르기는 포커스를 옮기지 않아서 손을 멈추면 저장한다.
        .task(id: draft) {
            guard draft != nil, focus == nil else { return }
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { commit() }
        }
    }

    private func card(_ method: PaymentMethod) -> some View {
        let current = subscriptions(method.id).filter {
            [.active, .trial].contains($0.phase(on: model.today))
        }
        let total = model.calculator(for: current).monthlyEquivalent(on: model.today).money
        return PaymentCard(
            method: method, subscriptions: current,
            amount: total.minorUnits > 0 ? model.text(total) : nil)
    }

    private func form(_ method: PaymentMethod) -> some View {
        let current = Binding(get: { draft ?? method }, set: { draft = $0 })
        let names = subscriptions(method.id).map(\.name).joined(separator: ", ")
        return GroupPanel(fill: .settingsPanel, border: .clear) {
            PanelRow(label: "이름") {
                TextField("이름", text: current.name)
                    .focused($focus, equals: .name)
            }
            PanelRow(label: "끝 네 자리") {
                TextField("끝 네 자리", text: current.lastDigits, prompt: Text("없음"))
                    .monospacedDigit()
                    // 저장된 카드로 전체 번호가 채워져도 끝 네 자리만 남긴다.
                    .textContentType(.creditCardNumber)
                    .amountKeyboard()
                    .focused($focus, equals: .last4)
            }
            PanelRow(label: "색") {
                HStack(spacing: Metrics.chipSpacing) {
                    ForEach(PaymentMethod.colors, id: \.self) { hex in
                        ColorChip(
                            name: Self.colorNames[hex] ?? hex, hex: hex,
                            isSelected: method.colorHex == hex
                        ) { current.wrappedValue.colorHex = hex }
                    }
                }
            }
            PanelRow(label: "무늬") {
                HStack(spacing: 8) {
                    ForEach(PaymentMethod.Pattern.allCases, id: \.self) { pattern in
                        PatternChip(
                            pattern: pattern, colorHex: method.colorHex,
                            isSelected: method.pattern == pattern
                        ) { current.wrappedValue.pattern = pattern }
                    }
                }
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

    /// 앞에 있는 카드부터. 고치는 중인 값도 카드에 바로 보인다.
    private var methods: [PaymentMethod] {
        let saved = model.library.paymentMethods
        let front = recent.compactMap { id in saved.first { $0.id == id } }
        return (front + saved.filter { !recent.contains($0.id) })
            .map { $0.id == draft?.id ? draft ?? $0 : $0 }
    }

    private func subscriptions(_ id: UUID) -> [Subscription] {
        model.library.subscriptions.filter { $0.paymentMethodID == id }
    }

    private func count(_ id: UUID) -> Int { subscriptions(id).count }

    // MARK: - 바꾸기

    private func select(_ id: UUID) {
        guard id != methods.first?.id else { return }
        commit()
        focus = nil
        withAnimation(animation) { bringToFront(id) }
    }

    private func add() {
        commit()
        let order = (model.library.paymentMethods.map(\.order).max() ?? 0) + 1
        let method = PaymentMethod(id: UUID(), name: "새 결제 수단", last4: nil, order: order)
        withAnimation(animation) {
            bringToFront(method.id)
            model.perform { try $0.save(method) }
        }
        focus = .name
    }

    private func remove(_ id: UUID) {
        draft = nil
        withAnimation(animation) { _ = model.perform { try $0.removePaymentMethod(id) } }
    }

    private func bringToFront(_ id: UUID) {
        recent = [id] + methods.map(\.id).filter { $0 != id }
    }

    private func commit() {
        guard let draft else { return }
        self.draft = nil
        let isBlank = draft.name.trimmingCharacters(in: .whitespaces).isEmpty
        let saved = model.library.paymentMethods.first { $0.id == draft.id }
        if !isBlank, let saved, draft != saved { model.perform { try $0.save(draft) } }
    }

    private var animation: Animation? { reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.22) }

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
                .aspectRatio(PaymentCard.size.width / PaymentCard.size.height, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 5))
                .padding(3)
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(Color.accentColor, lineWidth: 2)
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
