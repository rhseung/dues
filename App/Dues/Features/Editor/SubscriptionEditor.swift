import DuesData
import SwiftUI

struct SubscriptionEditor: View {
    @Environment(AppModel.self) private var model
    @State var draft: SubscriptionDraft
    let editing: UUID?
    @Binding var sheet: Sheet?

    @State private var amountText: String
    @State private var isChoosingIcon = false
    @State private var isConfirmingDuplicate = false
    @FocusState private var focus: Field?

    private enum Field { case name, amount }

    init(draft: SubscriptionDraft, editing: UUID?, sheet: Binding<Sheet?>) {
        _draft = State(initialValue: draft)
        _amountText = State(
            initialValue: editing == nil && draft.price.minorUnits == 0
                ? "" : draft.price.plainText)
        self.editing = editing
        _sheet = sheet
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 10) {
                    iconButton
                    basics
                    amount
                    options
                    notes
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            Divider()
            HStack {
                Button("취소") { sheet = editing.map(Sheet.detail) }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                if let problem {
                    Text(problem).font(.system(size: 12)).foregroundStyle(Color.increase)
                }
                Button(editing == nil ? "추가" : "저장") { save(allowDuplicate: false) }
                    .buttonStyle(.borderedProminent)
                    .tint(.accentPurple)
                    .keyboardShortcut(.defaultAction)
                    .disabled(ready == nil)
            }
            .controlSize(.large)
            .padding(.horizontal, 16)
            .frame(height: 56)
        }
        .font(.system(size: 13))
        .frame(width: 490, height: 573)
        .onAppear { focus = draft.name.isEmpty ? .name : (amountText.isEmpty ? .amount : nil) }
        .confirmationDialog("이미 있는 구독이에요", isPresented: $isConfirmingDuplicate) {
            Button("그래도 추가") { save(allowDuplicate: true) }
            Button("취소", role: .cancel) {}
        } message: {
            Text("이름과 시작일이 같은 \(draft.name) 구독이 있어요.")
        }
    }

    private var iconButton: some View {
        Button {
            isChoosingIcon = true
        } label: {
            ServiceIconView(icon: draft.icon, name: draft.name.isEmpty ? "?" : draft.name, size: 46)
        }
        .buttonStyle(.plain)
        .help("아이콘 바꾸기")
        .accessibilityLabel("아이콘 바꾸기")
        .popover(isPresented: $isChoosingIcon) { IconEditor(icon: $draft.icon) }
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
            PanelRow(label: "시작일") {
                DatePicker("시작일", selection: day($draft.startDay), displayedComponents: .date)
                    .labelsHidden()
            }
            OptionalDayRow(
                label: "무료 체험", day: $draft.trialEndDay,
                initial: draft.startDay.yearMonth.adding(months: 1).day(draft.startDay.day),
                earliest: draft.startDay)
            OptionalDayRow(
                label: "종료일", day: $draft.endDay,
                initial: draft.startDay.yearMonth.adding(months: 12).day(draft.startDay.day),
                earliest: draft.startDay)
        }
    }

    private var amount: some View {
        GroupPanel {
            PanelRow(label: "금액") {
                TextField("0", text: $amountText)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focus, equals: .amount)
                CurrencyPicker(currency: currency)
            }
        }
    }

    private var options: some View {
        GroupPanel {
            PanelRow(label: "카테고리", icon: "tag") {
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
            PanelRow(label: "알림", icon: "bell") {
                Picker("알림", selection: $draft.reminder) {
                    ForEach(reminders, id: \.self) { Text($0.label).tag($0) }
                }
                .compactMenu()
            }
        }
    }

    private var notes: some View {
        TextField("메모", text: $draft.notes, axis: .vertical)
            .textFieldStyle(.plain)
            .lineLimit(2...5)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.group, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.hairline) }
    }

    private var reminders: [Reminder] {
        let common: [Reminder] = [.standard, .off] + [0, 1, 2, 3, 7, 14].map(Reminder.daysBefore)
        return common.contains(draft.reminder) ? common : common + [draft.reminder]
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
        return result.problems.isEmpty ? result : nil
    }

    private var parsedPrice: Money? {
        let text = amountText.filter { $0 != "," && !$0.isWhitespace }
        return Decimal(strict: text).flatMap { Money($0, draft.price.currency) }
    }

    private var problem: String? {
        if !amountText.isEmpty, parsedPrice == nil { return "금액을 확인하세요" }
        if draft.problems.contains(.trialEndsBeforeStart) { return "체험이 시작 전에 끝나요" }
        if draft.problems.contains(.endsBeforeStart) { return "종료일이 시작일보다 빨라요" }
        return nil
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
