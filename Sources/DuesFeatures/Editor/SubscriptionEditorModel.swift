import DuesCore
import DuesData
import Foundation
import Observation

/// 구독 추가와 편집 화면의 상태.
@MainActor @Observable
public final class SubscriptionEditorModel {
    public var draft: SubscriptionDraft
    public var amountText: String
    public var cancelText: String
    /// 이름과 시작일이 같은 구독이 있어 정말 추가할지 묻는 중이다.
    public var isConfirmingDuplicate = false
    /// 고치는 구독. 새로 추가하는 중이면 `nil`.
    public let editing: UUID?

    private let workspace: Workspace

    public enum Problem: Hashable, Sendable {
        case badAmount, trialEndsBeforeStart, endsBeforeStart, badCancelPage
    }

    /// 무료 체험이 끝나고 처음 결제할 때까지.
    public struct Trial: Hashable, Sendable {
        public let lastFreeDay: CalendarDay
        public let firstCharge: CalendarDay
        public let price: Money?
    }

    public init(adding seed: EditorSeed, in workspace: Workspace) {
        self.workspace = workspace
        draft = seed.draft(in: workspace)
        amountText = ""
        cancelText = ""
        editing = nil
    }

    public init(editing subscription: Subscription, in workspace: Workspace) {
        self.workspace = workspace
        let draft = SubscriptionDraft(subscription, on: workspace.today)
        self.draft = draft
        amountText = draft.price.plainText
        cancelText = draft.cancelURL?.absoluteString ?? ""
        editing = subscription.id
    }

    // MARK: - 읽기

    public var library: Library { workspace.library }

    /// 편집하는 사이에 다른 곳에서 지워졌으면 `nil`.
    public var original: Subscription? { editing.flatMap(library.subscription) }

    /// 이름과 시작일이 같은 이미 있는 구독.
    public var twin: Subscription? { draft.twin(in: library.subscriptions) }

    /// 적은 금액. 아직 읽을 수 없으면 `nil`.
    public var price: Money? { Money(typed: amountText, draft.price.currency) }

    /// 나눠 낼 때 내 몫.
    public var share: Money? { draft.people > 1 ? price?.divided(by: draft.people) : nil }

    /// 통화를 바꾸면 적은 금액을 새 통화로 다시 읽는다.
    public var currency: CurrencyCode {
        get { draft.price.currency }
        set { draft.price = .zero(newValue) }
    }

    public var isTrialOver: Bool { draft.trialEndDay.map { $0 <= workspace.today } ?? false }

    public var trial: Trial? {
        guard let end = draft.trialEndDay, end > draft.startDay else { return nil }
        return Trial(lastFreeDay: end.adding(days: -1), firstCharge: end, price: price)
    }

    /// 체험과 종료일을 켰을 때 처음 보이는 날.
    public var suggestedTrialEnd: CalendarDay { sameDay(after: 1) }
    public var suggestedEnd: CalendarDay { sameDay(after: 12) }

    /// 해지 예정일을 켰을 때 처음 보이는 날. 다음 결제 하루 전이다.
    public var suggestedPlannedCancel: CalendarDay {
        let tomorrow = workspace.today.adding(days: 1)
        let day = preview.nextCharge(from: tomorrow)?.day.adding(days: -1) ?? tomorrow
        return max(day, draft.startDay)
    }

    /// 해지 예정일이 되기 전이나 그날에 돌아오는 결제일.
    public var chargeBeforePlannedCancel: CalendarDay? {
        guard let planned = draft.plannedCancelDay,
            let charge = preview.nextCharge(from: workspace.today)?.day, charge <= planned
        else { return nil }
        return charge
    }

    /// 이미 해지하거나 보관한 구독은 해지할 날을 정하지 않는다.
    public var canPlanCancel: Bool { preview.status == .active }

    /// 지금 저장하면 해지 예정일 전에 올 알림.
    public func plannedCancelReminders(
        _ settings: ReminderSettings, now: Date, in timeZone: TimeZone
    ) -> [PlannedReminder] {
        ReminderPlan.reminders(for: [preview], settings: settings, now: now, in: timeZone)
            .filter { if case .plannedCancel = $0.kind { true } else { false } }
    }

    public var reminderChoices: [Reminder] {
        let common: [Reminder] = [.standard, .off] + [0, 1, 2, 3, 7, 14].map(Reminder.daysBefore)
        return common.contains(draft.reminder) ? common : common + [draft.reminder]
    }

    public var canSave: Bool { ready != nil }

    /// 사용자에게 알려 줄 잘못. 아직 적지 않은 칸은 잘못으로 치지 않는다.
    public var problem: Problem? {
        if !amountText.isEmpty, price == nil { return .badAmount }
        if draft.problems.contains(.trialEndsBeforeStart) { return .trialEndsBeforeStart }
        if draft.problems.contains(.endsBeforeStart) { return .endsBeforeStart }
        if hasCancelText, URL(webAddress: cancelText) == nil { return .badCancelPage }
        return nil
    }

    // MARK: - 바꾸기

    /// 저장했으면 `true`. 같은 구독이 있으면 저장하지 않고 `isConfirmingDuplicate`를 켠다.
    public func save(allowDuplicate: Bool = false) -> Bool {
        guard let ready else { return false }
        if let editing {
            return workspace.perform {
                try $0.update(editing, with: ready, today: workspace.today)
            } != nil
        }
        if !allowDuplicate, twin != nil {
            isConfirmingDuplicate = true
            return false
        }
        return workspace.perform { try $0.add(ready, allowDuplicate: allowDuplicate) } != nil
    }

    /// 저장할 수 있는 값. 없으면 아직 고칠 것이 있다.
    private var ready: SubscriptionDraft? {
        guard let price else { return nil }
        var result = draft
        result.price = price
        result.cancelURL = URL(webAddress: cancelText)
        if result.cancelURL == nil, hasCancelText { return nil }
        return result.problems.isEmpty ? result : nil
    }

    private var hasCancelText: Bool { !cancelText.allSatisfy(\.isWhitespace) }

    /// 지금 적은 대로 저장했을 때의 구독.
    private var preview: Subscription {
        original.map { draft.updating($0, on: workspace.today) }
            ?? draft.makeSubscription(id: UUID())
    }

    private func sameDay(after months: Int) -> CalendarDay {
        draft.startDay.yearMonth.adding(months: months).day(draft.startDay.day)
    }
}
