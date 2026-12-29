import DuesCore
import DuesFeatures
import SwiftUI

struct SubscriptionEditor: View {
    @Environment(AppModel.self) private var model
    @State private var editor: SubscriptionEditorModel
    @Binding var sheet: Sheet?

    @State private var isChoosingIcon = false
    @State private var isConfirmingDelete = false
    @FocusState private var focus: Field?

    private enum Field { case name, amount }

    init(_ editor: SubscriptionEditorModel, sheet: Binding<Sheet?>) {
        _editor = State(initialValue: editor)
        _sheet = sheet
    }

    var body: some View {
        let draft = editor.draft
        let isNew = editor.editing == nil
        EditorChrome(
            title: isNew ? .subscriptionsAdd : .subscriptionsEdit,
            saveLabel: isNew ? .commonAdd : .commonSave,
            tint: Color(hex: draft.icon.accentHex(for: draft.name) ?? draft.icon.tint),
            problem: editor.problem.map(text), canSave: editor.canSave, cancel: cancel,
            delete: isNew ? nil : { isConfirmingDelete = true },
            save: { save() },
            fields: {
                iconButton
                basics
                amount
                options
                notes
            }
        )
        .onAppear {
            focus = draft.name.isEmpty ? .name : (editor.amountText.isEmpty ? .amount : nil)
        }
        .confirmationDialog(.alertDuplicateTitle, isPresented: $editor.isConfirmingDuplicate) {
            Button(.editorAddDuplicate) { save(allowDuplicate: true) }
            Button(.commonCancel, role: .cancel) {}
        } message: {
            let name = editor.twin?.name ?? draft.name
            Text(
                hasTrial ? .editorDuplicateByTrialStart(name) : .editorDuplicateByFirstPayment(name)
            )
        }
        .background {
            if let subscription = editor.original {
                Color.clear.confirmsDeletion(
                    of: subscription, isPresented: $isConfirmingDelete, sheet: $sheet)
            }
        }
    }

    private var iconButton: some View {
        let draft = editor.draft
        return Button {
            isChoosingIcon = true
        } label: {
            ServiceIconView(
                icon: draft.icon, name: draft.name.isEmpty ? "?" : draft.name,
                size: Metrics.editorIcon
            )
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "pencil")
                    .font(.system(size: Metrics.editorIcon * 0.17, weight: .bold))
                    .foregroundStyle(Color.window)
                    .frame(width: Metrics.editorIcon * 0.36, height: Metrics.editorIcon * 0.36)
                    .background(.primary, in: .circle)
                    .offset(x: 4, y: 4)
            }
            .padding(.bottom, 8)
        }
        .buttonStyle(.plain)
        .help(.iconChange)
        .accessibilityLabel(.iconChange)
        .sheet(isPresented: $isChoosingIcon) {
            IconEditor(icon: $editor.draft.icon, name: draft.name).iconEditorSheet()
        }
    }

    private var basics: some View {
        GroupPanel {
            PanelRow(label: .fieldName) {
                TextField(.editorServiceName, text: $editor.draft.name)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .focused($focus, equals: .name)
            }
            PanelRow(label: .fieldBillingCycle) { CyclePicker(cycle: $editor.draft.cycle) }
            PanelRow(label: startLabel) {
                DatePicker(
                    startLabel, selection: day($editor.draft.startDay), displayedComponents: .date
                )
                .labelsHidden()
            }
            OptionalDayRows(
                toggle: .editorTrial, label: .fieldTrialEnd,
                day: $editor.draft.trialEndDay, initial: editor.suggestedTrialEnd,
                earliest: editor.draft.startDay, explanation: editor.trial.map(text))
            OptionalDayRows(
                toggle: .editorHasEnd, label: .fieldEndDay, day: $editor.draft.endDay,
                initial: editor.suggestedEnd, earliest: editor.draft.startDay,
                explanation: editor.draft.endDay.map {
                    String(localized: .editorEndNote($0.monthAndDay))
                })
            if editor.canPlanCancel {
                OptionalDayRows(
                    toggle: .editorPlansCancel, label: .fieldPlannedCancel,
                    day: $editor.draft.plannedCancelDay,
                    initial: editor.suggestedPlannedCancel, earliest: editor.draft.startDay,
                    explanation: plannedCancelNote)
            }
        }
    }

    // 체험이 없으면 시작일에 바로 첫 결제가 일어난다.
    private var hasTrial: Bool { editor.draft.trialEndDay != nil }

    private var startLabel: LocalizedStringResource {
        hasTrial ? .editorTrialStart : .editorFirstPayment
    }

    private func text(_ trial: SubscriptionEditorModel.Trial) -> String {
        let (last, first) = (trial.lastFreeDay.monthAndDay, trial.firstCharge.monthAndDay)
        guard let price = trial.price else {
            return String(localized: .editorTrialNote(last, first))
        }
        return String(localized: .editorTrialNoteWithPrice(last, first, model.text(price)))
    }

    private var plannedCancelNote: String {
        let settings = model.settings.reminders
        let days = editor.plannedCancelReminders(settings, now: .now, in: .current)
            .map { String(localized: Reminder.daysBefore($0.time.daysBefore).label) }
        let reminder: LocalizedStringResource =
            if settings.plannedCancel.isEmpty {
                .editorCancelNoteOff
            } else if days.isEmpty {
                .editorCancelNotePassed
            } else {
                .editorCancelNoteReminders(days.joined(separator: ", "))
            }
        let payment = editor.chargeBeforePlannedCancel.map {
            String(localized: .editorCancelNotePaymentFirst($0.monthAndDay))
        }
        return [String(localized: reminder), payment].compactMap(\.self).joined(separator: " ")
    }

    private func text(_ problem: SubscriptionEditorModel.Problem) -> LocalizedStringResource {
        switch problem {
        case .badAmount: .editorProblemAmount
        case .trialEndsBeforeStart: .editorProblemTrialOrder
        case .endsBeforeStart:
            hasTrial ? .editorProblemEndBeforeTrial : .editorProblemEndBeforePayment
        case .badCancelPage: .editorProblemCancelPage
        }
    }

    private var amount: some View {
        GroupPanel {
            PanelRow(label: .fieldAmount) {
                TextField("0", text: $editor.amountText)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .amountKeyboard()
                    .focused($focus, equals: .amount)
                CurrencyPicker(currency: $editor.currency)
            }
            PanelRow(label: .editorPeople) {
                if let share = editor.share, !Metrics.splitsWideRows {
                    Text(.editorMyShare(model.text(share))).foregroundStyle(.secondary)
                }
                Stepper(
                    .editorPeopleCount(editor.draft.people),
                    value: $editor.draft.people,
                    in: SubscriptionDraft.allowedPeople
                )
                .fixedSize()
            }
            if let share = editor.share, Metrics.splitsWideRows {
                PanelRow(label: .fieldMyShare) { Text(model.text(share)).fontDesign(.rounded) }
            }
        }
    }

    private var options: some View {
        GroupPanel {
            PanelRow(label: .fieldCategory, icon: "tag") {
                if let category = model.library.category(editor.draft.categoryID) {
                    Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                        .padding(.trailing, -Metrics.menuInset)
                }
                GroupPicker(
                    label: .fieldCategory, selection: $editor.draft.categoryID,
                    choices: model.library.categories.map {
                        ($0.id, DefaultNames.shown($0.name))
                    })
            }
            PanelRow(label: .fieldPaymentMethod, icon: "creditcard") {
                GroupPicker(
                    label: .fieldPaymentMethod, selection: $editor.draft.paymentMethodID,
                    choices: model.library.paymentMethods.map { ($0.id, $0.label) })
            }
            PanelRow(label: .fieldList, icon: "list.bullet") {
                GroupPicker(
                    label: .fieldList, selection: $editor.draft.listID,
                    choices: model.library.lists.map { ($0.id, DefaultNames.shown($0.name)) })
            }
            PanelRow(label: .editorPaymentReminder, icon: "bell") {
                Picker(.editorPaymentReminder, selection: $editor.draft.reminder) {
                    ForEach(editor.reminderChoices, id: \.self) {
                        Text($0 == .standard ? model.settings.reminders.defaultLabel : $0.label)
                            .tag($0)
                    }
                }
                .panelMenu()
            }
            PanelRow(label: .fieldCancelPage, icon: "link") {
                TextField(
                    .fieldCancelPage, text: $editor.cancelText, prompt: Text(.editorWebAddress)
                )
                .textFieldStyle(.plain)
                .addressKeyboard()
                .multilineTextAlignment(.trailing)
            }
        }
    }

    private var notes: some View {
        TextField(.editorNotes, text: $editor.draft.notes, axis: .vertical)
            .textFieldStyle(.plain)
            .lineLimit(2...5)
            .padding(.horizontal, Spacing.card)
            .padding(.vertical, 12)
            .panelBackground()
    }

    private func day(_ day: Binding<CalendarDay>) -> Binding<Date> {
        Binding(get: { day.wrappedValue.date }, set: { day.wrappedValue = CalendarDay($0) })
    }

    private func cancel() {
        #if os(iOS)
            // 취소가 화면 왼쪽 위에 있어서 뒤로 가기로 읽힌다.
            sheet = editor.editing.map(Sheet.detail) ?? .presets(startDay: editor.draft.startDay)
        #else
            sheet = editor.editing.map(Sheet.detail)
        #endif
    }

    private func save(allowDuplicate: Bool = false) {
        if editor.save(allowDuplicate: allowDuplicate) {
            sheet = editor.editing.map(Sheet.detail)
            if editor.draft.plannedCancelDay != nil { model.allowReminders() }
        }
    }
}
