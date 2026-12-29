import DuesCore
import DuesFeatures
import SwiftUI

struct PaymentMethodSettings: View {
    /// 위쪽에 도구 막대가 있으면 막대가 이미 흐리게 한다.
    let fadingEdges: Edge.Set
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var methods: PaymentMethodsModel
    @State private var removing: PaymentMethod?
    /// 스크롤하지 않고 모든 카드를 보여 주는 데 필요한 높이.
    @State private var gridHeight = CGFloat.infinity
    @State private var pageHeight = CGFloat.infinity
    @FocusState private var focus: Field?

    private static let edge: CGFloat = 20

    private enum Field { case name, last4 }

    init(_ methods: PaymentMethodsModel, fadingEdges: Edge.Set = .bottom) {
        _methods = State(initialValue: methods)
        self.fadingEdges = fadingEdges
    }

    var body: some View {
        let current = methods.current
        VStack(spacing: 0) {
            if let current {
                ScrollViewReader { proxy in
                    grid(current: current.id, proxy: proxy)
                }
                form(current)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            } else {
                Text(.paymentMethodsEmpty).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 240)
            }
        }
        // `minHeight`가 없으면 넘친 높이가 위아래로 나뉘어 카드가 도구 막대 밑으로 들어간다.
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { pageHeight = $0 }
        .pageActions {
            Button(.paymentMethodsAdd, systemImage: "plus", action: add).help(.paymentMethodsAdd)
            Button(.commonDelete, systemImage: "trash") {
                guard let current else { return }
                if methods.subscriptions(current.id).isEmpty {
                    remove(current.id)
                } else {
                    removing = current
                }
            }
            .help(.commonDelete)
            .disabled(current == nil)
        }
        .removalDialog($removing, count: { methods.subscriptions($0).count }, remove: remove)
        .onChange(of: focus) { if focus == nil { methods.commit() } }
        .onDisappear { methods.commit() }
    }

    /// 카드가 많으면 카드만 스크롤된다. 편집 칸은 늘 보여야 고른 카드를 바로 고칠 수 있다.
    private func grid(current: UUID, proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(methods.methods) { method in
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
        PaymentCard(
            method: method, subscriptions: methods.running(method.id),
            amount: methods.monthlyTotal(method.id).map(model.text), isSelected: isSelected
        ) {
            methods.select(method.id)
            focus = nil
        }
    }

    private func form(_ method: PaymentMethod) -> some View {
        let current = Binding(get: { methods.form ?? method }, set: { methods.form = $0 })
        let names = methods.subscriptions(method.id).map(\.name).joined(separator: ", ")
        return GroupPanel(fill: .settingsPanel, border: .clear) {
            PanelRow(label: .fieldName) {
                TextField(.fieldName, text: current.name, prompt: Text(method.name))
                    .focused($focus, equals: .name)
            }
            PanelRow(label: .paymentMethodsLast4) {
                TextField(.paymentMethodsLast4, text: current.typedLast4, prompt: Text(.commonNone))
                    .fontDesign(.rounded).monospacedDigit()
                    // 저장된 카드로 전체 번호가 채워져도 끝 네 자리만 남긴다.
                    .textContentType(.creditCardNumber)
                    .amountKeyboard()
                    .focused($focus, equals: .last4)
            }
            // 칩이 글자보다 커서 줄이 다른 줄보다 높아지지 않게 여백 쪽으로 넘긴다.
            PanelRow(label: .colorTitle) {
                HStack(spacing: Metrics.chipSpacing) {
                    ForEach(PaymentMethod.colors, id: \.self) { hex in
                        ColorChip(
                            name: Self.colorNames[hex] ?? .colorTitle, hex: hex,
                            isSelected: method.colorHex == hex
                        ) {
                            current.wrappedValue.colorHex = hex
                            methods.commit()
                        }
                    }
                }
                .padding(.vertical, -4)
            }
            PanelRow(label: .paymentMethodsPattern) {
                HStack(spacing: 8) {
                    ForEach(PaymentMethod.Pattern.allCases, id: \.self) { pattern in
                        PatternChip(
                            pattern: pattern, colorHex: method.colorHex,
                            isSelected: method.pattern == pattern
                        ) {
                            current.wrappedValue.pattern = pattern
                            methods.commit()
                        }
                    }
                }
                .padding(.vertical, -4)
            }
            PanelRow(label: .paymentMethodsSubscriptions) {
                Text(names.isEmpty ? String(localized: .commonNone) : names).lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .textFieldStyle(.plain)
        .multilineTextAlignment(.trailing)
        .onSubmit { methods.commit() }
    }

    private func add() {
        let id = UUID()
        focus = nil
        withAnimation(animation) {
            methods.add(id, name: String(localized: .paymentMethodsNewName))
        } completion: {
            // 카드가 늘어나는 중에 포커스를 주면 iPhone에서 이름 칸이 키보드에 가린다.
            if methods.startNaming(id) { focus = .name }
        }
    }

    private func remove(_ id: UUID) {
        withAnimation(animation) { methods.remove(id) }
    }

    private var animation: Animation? { reduceMotion ? nil : .smooth(duration: 0.3) }

    private static let colorNames: [String: LocalizedStringResource] = [
        "22335C": .colorNavy, "1D6B4E": .colorGreen, "A8432C": .colorBrick, "5A49B8": .colorPurple,
        "1A66B8": .colorBlue,
        "1F1F22": .colorBlack, "E6D6B4": .colorSand, "D5D9DF": .colorSilver,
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
