import DuesData
import SwiftUI

struct SubscriptionEditor: View {
    @Environment(AppModel.self) private var model
    @State var draft: SubscriptionDraft
    let editing: UUID?
    @Binding var sheet: Sheet?

    @State private var amountText: String
    @State private var cancelText: String
    @State private var isChoosingIcon = false
    @State private var isConfirmingDuplicate = false
    @State private var isConfirmingDelete = false
    @FocusState private var focus: Field?

    private enum Field { case name, amount }

    init(draft: SubscriptionDraft, editing: UUID?, sheet: Binding<Sheet?>) {
        _draft = State(initialValue: draft)
        _amountText = State(
            initialValue: editing == nil && draft.price.minorUnits == 0
                ? "" : draft.price.plainText)
        _cancelText = State(initialValue: draft.cancelURL?.absoluteString ?? "")
        self.editing = editing
        _sheet = sheet
    }

    var body: some View {
        EditorChrome(
            title: editing == nil ? "구독 추가" : "구독 편집", saveLabel: editing == nil ? "추가" : "저장",
            tint: Color(hex: draft.icon.accentHex(for: draft.name) ?? draft.icon.tint),
            problem: problem, canSave: ready != nil, cancel: cancel,
            delete: editing == nil ? nil : { isConfirmingDelete = true },
            save: { save(allowDuplicate: false) },
            fields: {
                iconButton
                basics
                amount
                options
                notes
            }
        )
        .onAppear { focus = draft.name.isEmpty ? .name : (amountText.isEmpty ? .amount : nil) }
        .confirmationDialog("이미 있는 구독이에요", isPresented: $isConfirmingDuplicate) {
            Button("그래도 추가") { save(allowDuplicate: true) }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이름과 \(startLabel)이 같은 \(draft.name) 구독이 있어요.")
        }
        .background {
            if let subscription = editing.flatMap(model.library.subscription) {
                Color.clear.confirmsDeletion(
                    of: subscription, isPresented: $isConfirmingDelete, sheet: $sheet)
            }
        }
    }

    private var iconButton: some View {
        Button {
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
            IconEditor(icon: $draft.icon, name: draft.name).iconEditorSheet()
        }
    }

    private var basics: some View {
        GroupPanel {
            PanelRow(label: "이름") {
                TextField("서비스 이름", text: $draft.name)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .focused($focus, equals: .name)
            }
            PanelRow(label: "결제 주기") { CyclePicker(cycle: $draft.cycle) }
            PanelRow(label: startLabel) {
                DatePicker(startLabel, selection: day($draft.startDay), displayedComponents: .date)
                    .labelsHidden()
            }
            OptionalDayRows(
                toggle: isTrialOver ? "무료 체험" : "무료 체험 중", label: "체험 종료일",
                day: $draft.trialEndDay,
                initial: draft.startDay.yearMonth.adding(months: 1).day(draft.startDay.day),
                earliest: draft.startDay, explanation: trialExplanation)
            OptionalDayRows(
                toggle: "끝나는 날이 정해져 있음", label: "종료일", day: $draft.endDay,
                initial: draft.startDay.yearMonth.adding(months: 12).day(draft.startDay.day),
                earliest: draft.startDay,
                explanation: draft.endDay.map { "\(text($0))까지만 결제되고, 그 뒤로는 결제되지 않아요." })
        }
    }

    // 체험이 없으면 시작일에 바로 첫 결제가 일어난다.
    private var startLabel: String { draft.trialEndDay == nil ? "첫 결제일" : "체험 시작일" }

    private var isTrialOver: Bool { draft.trialEndDay.map { $0 <= model.today } ?? false }

    private var trialExplanation: String? {
        guard let end = draft.trialEndDay, end > draft.startDay else { return nil }
        let price = parsedPrice.map { " \(model.text($0))" } ?? ""
        return "\(text(end.adding(days: -1)))까지 무료, \(text(end))에 첫 결제\(price)"
    }

    // 연도는 바로 위 날짜 칸에 보인다.
    private func text(_ day: CalendarDay) -> String {
        "\(day.month)월 \(day.day)일"
    }

    private var amount: some View {
        GroupPanel {
            PanelRow(label: "금액") {
                TextField("0", text: $amountText)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .amountKeyboard()
                    .focused($focus, equals: .amount)
                CurrencyPicker(currency: currency)
            }
            PanelRow(label: "나눠 내는 인원") {
                if let share, !Metrics.splitsWideRows {
                    Text("내 부담 \(model.text(share))").foregroundStyle(.secondary)
                }
                Stepper(
                    draft.people == 1 ? "혼자" : "\(draft.people)명", value: $draft.people,
                    in: SubscriptionDraft.allowedPeople
                )
                .fixedSize()
            }
            if let share, Metrics.splitsWideRows {
                PanelRow(label: "내 부담") { Text(model.text(share)).fontDesign(.rounded) }
            }
        }
    }

    private var share: Money? {
        draft.people > 1 ? parsedPrice?.divided(by: draft.people) : nil
    }

    private var options: some View {
        GroupPanel {
            PanelRow(label: "카테고리", icon: "tag") {
                if let category = model.library.category(draft.categoryID) {
                    Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                        .padding(.trailing, -Metrics.menuInset)
                }
                GroupPicker(
                    label: "카테고리", selection: $draft.categoryID,
                    choices: model.library.categories.map { ($0.id, $0.name) })
            }
            PanelRow(label: "결제 수단", icon: "creditcard") {
                GroupPicker(
                    label: "결제 수단", selection: $draft.paymentMethodID,
                    choices: model.library.paymentMethods.map { ($0.id, $0.label) })
            }
            PanelRow(label: "목록", icon: "list.bullet") {
                GroupPicker(
                    label: "목록", selection: $draft.listID,
                    choices: model.library.lists.map { ($0.id, $0.name) })
            }
            PanelRow(label: "결제 알림", icon: "bell") {
                Picker("결제 알림", selection: $draft.reminder) {
                    ForEach(reminders, id: \.self) {
                        Text($0 == .standard ? standardReminder : $0.label).tag($0)
                    }
                }
                .panelMenu()
            }
            PanelRow(label: "해지 페이지", icon: "link") {
                TextField("해지 페이지", text: $cancelText, prompt: Text("웹 주소"))
                    .textFieldStyle(.plain)
                    .addressKeyboard()
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private var notes: some View {
        TextField("메모", text: $draft.notes, axis: .vertical)
            .textFieldStyle(.plain)
            .lineLimit(2...5)
            .padding(.horizontal, Spacing.card)
            .padding(.vertical, 12)
            .panelBackground()
    }

    private var reminders: [Reminder] {
        let common: [Reminder] = [.standard, .off] + [0, 1, 2, 3, 7, 14].map(Reminder.daysBefore)
        return common.contains(draft.reminder) ? common : common + [draft.reminder]
    }

    private var standardReminder: String {
        let defaults = model.settings.reminders
        let times = [defaults.first, defaults.second].compactMap(\.self)
        guard defaults.isEnabled, let first = times.first else { return "기본값 (없음)" }
        return "기본값 (\(first.label)\(times.count > 1 ? " 외 1번" : ""))"
    }

    private var currency: Binding<CurrencyCode> {
        Binding(
            get: { draft.price.currency }, set: { draft.price = .zero($0) })
    }

    private func day(_ day: Binding<CalendarDay>) -> Binding<Date> {
        Binding(get: { day.wrappedValue.date }, set: { day.wrappedValue = CalendarDay($0) })
    }

    /// 저장할 수 있는 값. 없으면 아직 고칠 것이 있다.
    private var ready: SubscriptionDraft? {
        guard let price = parsedPrice else { return nil }
        var result = draft
        result.price = price
        result.cancelURL = URL(webAddress: cancelText)
        if result.cancelURL == nil, hasCancelText { return nil }
        return result.problems.isEmpty ? result : nil
    }

    private var parsedPrice: Money? {
        let text = amountText.filter { $0 != "," && !$0.isWhitespace }
        return Decimal(strict: text).flatMap { Money($0, draft.price.currency) }
    }

    private var hasCancelText: Bool { !cancelText.allSatisfy(\.isWhitespace) }

    private var problem: String? {
        if !amountText.isEmpty, parsedPrice == nil { return "금액을 확인하세요" }
        if draft.problems.contains(.trialEndsBeforeStart) { return "체험이 시작 전에 끝나요" }
        if draft.problems.contains(.endsBeforeStart) { return "종료일이 \(startLabel)보다 빨라요" }
        if hasCancelText, URL(webAddress: cancelText) == nil { return "해지 페이지 주소를 확인하세요" }
        return nil
    }

    private func cancel() {
        #if os(iOS)
            // 취소가 화면 왼쪽 위에 있어서 뒤로 가기로 읽힌다.
            sheet = editing.map(Sheet.detail) ?? .presets(startDay: draft.startDay)
        #else
            sheet = editing.map(Sheet.detail)
        #endif
    }

    private func save(allowDuplicate: Bool) {
        guard let ready else { return }
        if let editing {
            let saved = model.perform {
                try $0.update(editing, with: ready, today: model.today)
            }
            if saved != nil { sheet = .detail(editing) }
            return
        }
        let hasTwin = model.library.subscriptions.contains {
            $0.name == ready.name && $0.startDay == ready.startDay
        }
        if hasTwin, !allowDuplicate {
            isConfirmingDuplicate = true
        } else if model.perform({ try $0.add(ready, allowDuplicate: allowDuplicate) }) != nil {
            sheet = nil
        }
    }
}
