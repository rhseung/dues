import DuesCore
import DuesData
import Foundation
import Observation

/// 결제 수단 설정의 상태. 고친 값은 `commit()`에서 저장한다.
@MainActor @Observable
public final class PaymentMethodsModel {
    /// 없거나 지운 카드면 첫 카드를 고른 것으로 본다.
    private var selected: UUID?
    private var draft: PaymentMethod?

    private let workspace: Workspace

    public init(in workspace: Workspace) { self.workspace = workspace }

    // MARK: - 읽기

    /// 고치는 중인 값도 카드에 바로 보인다.
    public var methods: [PaymentMethod] { saved.map { $0.id == draft?.id ? edited(from: $0) : $0 } }

    public var current: PaymentMethod? {
        let methods = methods
        return methods.first { $0.id == selected } ?? methods.first
    }

    /// 입력 칸에 보이는 값. `current`와 달리 비운 이름도 그대로다.
    public var form: PaymentMethod? {
        get { draft ?? current }
        set { draft = newValue }
    }

    public func subscriptions(_ id: UUID) -> [Subscription] {
        workspace.library.subscriptions.filter { $0.paymentMethodID == id }
    }

    /// 지금 이 수단으로 내는 구독.
    public func running(_ id: UUID) -> [Subscription] {
        subscriptions(id).filter { $0.phase(on: workspace.today).isRunning }
    }

    /// 한 달에 이 수단으로 내는 금액. 낼 것이 없으면 `nil`.
    public func monthlyTotal(_ id: UUID) -> Money? {
        let total = workspace.calculator(for: running(id))
            .monthlyEquivalent(on: workspace.today).money
        return total.minorUnits > 0 ? total : nil
    }

    // MARK: - 바꾸기

    public func select(_ id: UUID) {
        commit()
        selected = id
    }

    public func add(_ id: UUID, name: String) {
        commit()
        let order = (saved.map(\.order).max() ?? 0) + 1
        selected = id
        workspace.perform {
            try $0.save(PaymentMethod(id: id, name: name, last4: nil, order: order))
        }
    }

    /// 이름을 바로 쓸 수 있게 칸을 비운다. 쓰지 않으면 저장한 이름이 남는다.
    /// 그사이 다른 카드를 골랐으면 그 카드의 양식을 덮어쓰지 않고 `false`를 돌려준다.
    public func startNaming(_ id: UUID) -> Bool {
        guard selected == id, var blank = saved.first(where: { $0.id == id }) else { return false }
        blank.name = ""
        draft = blank
        return true
    }

    /// 지운 자리의 앞 카드를 고른다.
    public func remove(_ id: UUID) {
        draft = nil
        let ids = saved.map(\.id)
        let index = ids.firstIndex(of: id) ?? 0
        selected = index > 0 ? ids[index - 1] : ids.dropFirst().first
        workspace.perform { try $0.removePaymentMethod(id) }
    }

    public func commit() {
        let old = saved.first { $0.id == draft?.id }
        let new = old.map(edited)
        draft = nil
        if let new, new != old { workspace.perform { try $0.save(new) } }
    }

    private var saved: [PaymentMethod] { workspace.library.paymentMethods }

    /// 이름을 비웠으면 저장한 이름을 쓴다.
    private func edited(from saved: PaymentMethod) -> PaymentMethod {
        guard var edited = draft else { return saved }
        if edited.name.trimmingCharacters(in: .whitespaces).isEmpty { edited.name = saved.name }
        return edited
    }
}
