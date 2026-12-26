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
            title: isNew ? "구독 추가" : "구독 편집", saveLabel: isNew ? "추가" : "저장",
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
        .confirmationDialog("이미 있는 구독이에요", isPresented: $editor.isConfirmingDuplicate) {
            Button("그래도 추가") { save(allowDuplicate: true) }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이름과 \(startLabel)이 같은 \(editor.twin?.name ?? draft.name) 구독이 있어요.")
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
        .help("아이콘 바꾸기")
        .accessibilityLabel("아이콘 바꾸기")
        .sheet(isPresented: $isChoosingIcon) {
            IconEditor(icon: $editor.draft.icon, name: draft.name).iconEditorSheet()
        }
    }

    private var basics: some View {
        GroupPanel {
            PanelRow(label: "이름") {
                TextField("서비스 이름", text: $editor.draft.name)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .focused($focus, equals: .name)
            }
            PanelRow(label: "결제 주기") { CyclePicker(cycle: $editor.draft.cycle) }
            PanelRow(label: startLabel) {
                DatePicker(
                    startLabel, selection: day($editor.draft.startDay), displayedComponents: .date
                )
                .labelsHidden()
            }
            OptionalDayRows(
                toggle: editor.isTrialOver ? "무료 체험" : "무료 체험 중", label: "체험 종료일",
                day: $editor.draft.trialEndDay, initial: editor.suggestedTrialEnd,
                earliest: editor.draft.startDay, explanation: editor.trial.map(text))
            OptionalDayRows(
                toggle: "끝나는 날이 정해져 있음", label: "종료일", day: $editor.draft.endDay,
                initial: editor.suggestedEnd, earliest: editor.draft.startDay,
                explanation: editor.draft.endDay.map {
                    "\(text($0))까지만 결제되고, 그 뒤로는 결제되지 않아요."
                })
            if editor.canPlanCancel {
                OptionalDayRows(
                    toggle: "해지할 예정", label: "해지 예정일", day: $editor.draft.plannedCancelDay,
                    initial: editor.suggestedPlannedCancel, earliest: editor.draft.startDay,
                    explanation: plannedCancelNote)
            }
        }
    }

    // 체험이 없으면 시작일에 바로 첫 결제가 일어난다.
    private var startLabel: String { editor.draft.trialEndDay == nil ? "첫 결제일" : "체험 시작일" }

    private func text(_ trial: SubscriptionEditorModel.Trial) -> String {
        let price = trial.price.map { " \(model.text($0))" } ?? ""
        return "\(text(trial.lastFreeDay))까지 무료, \(text(trial.firstCharge))에 첫 결제\(price)"
    }

    private var plannedCancelNote: String {
        let settings = model.settings.reminders
        let days = editor.plannedCancelReminders(settings, now: .now, in: .current)
            .map { Reminder.daysBefore($0.time.daysBefore).label }
        let reminder =
            if settings.plannedCancel.isEmpty {
                "설정에서 해지 예정 알림을 꺼 두어 알리지 않아요."
            } else if days.isEmpty {
                "알릴 때가 이미 지나서 알리지 않아요."
            } else {
                "\(days.formatted(.list(type: .and, width: .narrow)))에 알려 줘요."
            }
        let charge = editor.chargeBeforePlannedCancel.map { " \(text($0)) 결제가 먼저 있어요." } ?? ""
        return reminder + charge
    }

    // 연도는 바로 위 날짜 칸에 보인다.
    private func text(_ day: CalendarDay) -> String {
        "\(day.month)월 \(day.day)일"
    }

    private func text(_ problem: SubscriptionEditorModel.Problem) -> String {
        switch problem {
        case .badAmount: "금액을 확인하세요"
        case .trialEndsBeforeStart: "체험이 시작 전에 끝나요"
        case .endsBeforeStart: "종료일이 \(startLabel)보다 빨라요"
        case .badCancelPage: "해지 페이지 주소를 확인하세요"
        }
    }

    private var amount: some View {
        GroupPanel {
            PanelRow(label: "금액") {
                TextField("0", text: $editor.amountText)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .amountKeyboard()
                    .focused($focus, equals: .amount)
                CurrencyPicker(currency: $editor.currency)
            }
            PanelRow(label: "나눠 내는 인원") {
                if let share = editor.share, !Metrics.splitsWideRows {
                    Text("내 부담 \(model.text(share))").foregroundStyle(.secondary)
                }
                Stepper(
                    editor.draft.people == 1 ? "혼자" : "\(editor.draft.people)명",
                    value: $editor.draft.people,
                    in: SubscriptionDraft.allowedPeople
                )
                .fixedSize()
            }
            if let share = editor.share, Metrics.splitsWideRows {
                PanelRow(label: "내 부담") { Text(model.text(share)).fontDesign(.rounded) }
            }
        }
    }

    private var options: some View {
        GroupPanel {
            PanelRow(label: "카테고리", icon: "tag") {
                if let category = model.library.category(editor.draft.categoryID) {
                    Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                        .padding(.trailing, -Metrics.menuInset)
                }
                GroupPicker(
                    label: "카테고리", selection: $editor.draft.categoryID,
                    choices: model.library.categories.map { ($0.id, $0.name) })
            }
            PanelRow(label: "결제 수단", icon: "creditcard") {
                GroupPicker(
                    label: "결제 수단", selection: $editor.draft.paymentMethodID,
                    choices: model.library.paymentMethods.map { ($0.id, $0.label) })
            }
            PanelRow(label: "목록", icon: "list.bullet") {
                GroupPicker(
                    label: "목록", selection: $editor.draft.listID,
                    choices: model.library.lists.map { ($0.id, $0.name) })
            }
            PanelRow(label: "결제 알림", icon: "bell") {
                Picker("결제 알림", selection: $editor.draft.reminder) {
                    ForEach(editor.reminderChoices, id: \.self) {
                        Text($0 == .standard ? model.settings.reminders.defaultLabel : $0.label)
                            .tag($0)
                    }
                }
                .panelMenu()
            }
            PanelRow(label: "해지 페이지", icon: "link") {
                TextField("해지 페이지", text: $editor.cancelText, prompt: Text("웹 주소"))
                    .textFieldStyle(.plain)
                    .addressKeyboard()
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private var notes: some View {
        TextField("메모", text: $editor.draft.notes, axis: .vertical)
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
