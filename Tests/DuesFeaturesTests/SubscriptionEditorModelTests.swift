import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct SubscriptionEditorModelTests {
    private func adding(_ name: String, in workspace: Workspace) throws -> SubscriptionEditorModel {
        SubscriptionEditorModel(
            adding: EditorSeed(name: name, startDay: try day("2026-01-09")), in: workspace)
    }

    @Test func spacesAroundTheNameStillAskAboutTheDuplicate() throws {
        let workspace = try makeWorkspace(draft())
        let editor = try adding("Netflix ", in: workspace)
        editor.amountText = "17,000"
        #expect(!editor.save())
        #expect(editor.isConfirmingDuplicate)
        #expect(editor.twin?.name == "Netflix")
        #expect(workspace.library.subscriptions.count == 1)
        #expect(editor.save(allowDuplicate: true))
        #expect(workspace.library.subscriptions.map(\.name) == ["Netflix", "Netflix"])
    }

    @Test func presetsFillTheForm() throws {
        let workspace = try makeWorkspace()
        let preset = try #require(ServicePreset.matching("Netflix"))
        let editor = SubscriptionEditorModel(
            adding: EditorSeed(preset: preset, startDay: workspace.today), in: workspace)
        #expect(editor.draft.name == preset.name)
        #expect(editor.draft.icon == preset.icon)
        #expect(workspace.library.category(editor.draft.categoryID)?.name == preset.categoryName)
        #expect(editor.draft.listID == workspace.library.lists.first?.id)
        #expect(editor.amountText.isEmpty)
        #expect(!editor.canSave)
        #expect(editor.problem == nil)
    }

    @Test func problemsAppearOnlyForWhatWasTyped() throws {
        let editor = try adding("시험", in: makeWorkspace())
        editor.amountText = "만원"
        #expect(editor.problem == .badAmount)
        editor.amountText = "10000"
        #expect(editor.problem == nil && editor.canSave)
        editor.cancelText = "해지"
        #expect(editor.problem == .badCancelPage && !editor.canSave)
        editor.cancelText = " "
        editor.draft.endDay = try day("2026-01-01")
        #expect(editor.problem == .endsBeforeStart)
        editor.draft.trialEndDay = try day("2026-01-01")
        #expect(editor.problem == .trialEndsBeforeStart)
    }

    @Test func trialsExplainTheFirstCharge() throws {
        let editor = try adding("시험", in: makeWorkspace())
        #expect(editor.trial == nil)
        editor.draft.trialEndDay = editor.suggestedTrialEnd
        editor.amountText = "9900"
        let trial = try #require(editor.trial)
        #expect(trial.lastFreeDay.iso == "2026-02-08")
        #expect(trial.firstCharge.iso == "2026-02-09")
        #expect(trial.price == won(9_900))
        #expect(editor.isTrialOver)
        #expect(editor.suggestedEnd.iso == "2027-01-09")
    }

    @Test func sharedPlansShowMyPartInTheChosenCurrency() throws {
        let editor = try adding("시험", in: makeWorkspace())
        editor.amountText = "20"
        #expect(editor.share == nil)
        editor.draft.people = 4
        #expect(editor.share == won(5))
        editor.currency = .usd
        #expect(editor.price == Money(minorUnits: 2_000, currency: .usd))
        #expect(editor.share == Money(minorUnits: 500, currency: .usd))
    }

    @Test func plannedCancelStartsTheDayBeforeTheNextCharge() throws {
        let workspace = try makeWorkspace(draft())
        let subscription = try #require(workspace.library.subscriptions.first)
        let editor = SubscriptionEditorModel(editing: subscription, in: workspace)
        let planned = editor.suggestedPlannedCancel
        let next = try #require(
            subscription.nextCharge(from: workspace.today.adding(days: 1))?.day)
        #expect(planned == next.adding(days: -1))
        editor.draft.plannedCancelDay = planned
        #expect(editor.chargeBeforePlannedCancel == nil)
        editor.draft.plannedCancelDay = next
        #expect(editor.chargeBeforePlannedCancel == next)

        let seoul = try #require(TimeZone(identifier: "Asia/Seoul"))
        func days(on day: CalendarDay) -> [Int] {
            editor.plannedCancelReminders(
                .init(), now: day.date(hour: 12, minute: 0, in: seoul), in: seoul
            ).map(\.time.daysBefore)
        }
        #expect(days(on: next.adding(days: -10)) == [3, 1])
        #expect(days(on: next.adding(days: -2)) == [1])
        #expect(days(on: next).isEmpty)

        workspace.perform { try $0.setStatus(subscription.id, to: .canceled(on: workspace.today)) }
        #expect(!editor.canPlanCancel)
    }

    @Test func editingKeepsWhatWasSaved() throws {
        var saved = try draft()
        saved.reminder = .daysBefore(5)
        saved.cancelURL = URL(string: "https://netflix.com/cancel")
        let workspace = try makeWorkspace(saved)
        let subscription = try #require(workspace.library.subscriptions.first)
        let editor = SubscriptionEditorModel(editing: subscription, in: workspace)
        #expect(editor.amountText == "17000")
        #expect(editor.cancelText == "https://netflix.com/cancel")
        #expect(editor.reminderChoices.last == .daysBefore(5))
        #expect(editor.original == subscription)
        editor.draft.notes = "가족"
        #expect(editor.save())
        let updated = try #require(workspace.library.subscriptions.first)
        #expect(updated.notes == "가족")
        #expect(updated.prices == subscription.prices)
        workspace.perform { try $0.delete(subscription.id) }
        #expect(editor.original == nil)
    }
}
