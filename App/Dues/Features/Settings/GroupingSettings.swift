import AppKit
import DuesData
import SwiftUI

struct CategorySettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let categories = model.library.categories
        GroupingPage(
            items: categories, addLabel: "카테고리 추가",
            footer: "카테고리 색은 통계 차트와 목록에 쓰여요.",
            count: { id in model.library.subscriptions.count { $0.categoryID == id } },
            add: {
                DuesCore.Category(
                    id: UUID(), name: "새 카테고리", colorHex: "7C6CF6",
                    order: (categories.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removeCategory(id) } },
            extra: { item in
                ColorPicker(
                    "색",
                    selection: Binding(
                        get: { Color(hex: item.wrappedValue.colorHex) },
                        set: { item.wrappedValue.colorHex = NSColor($0).hex }),
                    supportsOpacity: false
                )
                .labelsHidden()
            })
    }
}

struct ListSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let lists = model.library.lists
        GroupingPage(
            items: lists, addLabel: "목록 추가", footer: "목록은 메인 창 왼쪽 위 메뉴에서 바꿔 볼 수 있어요.",
            count: { id in model.library.subscriptions.count { $0.listID == id } },
            add: {
                SubscriptionList(id: UUID(), name: "새 목록", order: (lists.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removeList(id) } },
            extra: { _ in EmptyView() })
    }
}

struct PaymentMethodSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let methods = model.library.paymentMethods
        GroupingPage(
            items: methods, addLabel: "결제 수단 추가", footer: "카드 번호는 끝 네 자리만 저장해요.",
            count: { id in model.library.subscriptions.count { $0.paymentMethodID == id } },
            add: {
                PaymentMethod(
                    id: UUID(), name: "새 결제 수단", last4: nil, order: (methods.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removePaymentMethod(id) } },
            extra: { item in
                TextField(
                    "끝 네 자리",
                    text: Binding(
                        get: { item.wrappedValue.last4 ?? "" },
                        set: { text in
                            let digits = text.filter(\.isASCIIDigit).suffix(4)
                            item.wrappedValue.last4 = digits.isEmpty ? nil : String(digits)
                        }), prompt: Text("끝 네 자리")
                )
                .labelsHidden()
                .frame(width: 80)
            })
    }
}

extension Character {
    fileprivate var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}

protocol NamedGrouping: Identifiable, Hashable where ID == UUID {
    var name: String { get set }
}

extension DuesCore.Category: NamedGrouping {}
extension SubscriptionList: NamedGrouping {}
extension PaymentMethod: NamedGrouping {}

struct GroupingPage<Item: NamedGrouping, Extra: View>: View {
    let items: [Item]
    let addLabel: String
    let footer: String
    let count: (UUID) -> Int
    let add: () -> Item
    let save: (Item) -> Void
    let remove: (UUID) -> Void
    @ViewBuilder let extra: (Binding<Item>) -> Extra
    @State private var removing: Item?

    var body: some View {
        Form {
            Section {
                ForEach(items) { item in
                    GroupingRow(
                        item: item, count: count(item.id), save: save,
                        remove: {
                            if count(item.id) == 0 { remove(item.id) } else { removing = item }
                        }, extra: extra)
                }
                Button(addLabel, systemImage: "plus") { save(add()) }.buttonStyle(.borderless)
            } footer: {
                Text(footer)
            }
        }
        .confirmationDialog(
            "\(removing?.name ?? "")을(를) 지울까요?",
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })
        ) {
            Button("지우기", role: .destructive) { if let id = removing?.id { remove(id) } }
            Button("취소", role: .cancel) {}
        } message: {
            Text("구독 \(removing.map { count($0.id) } ?? 0)개는 지워지지 않고 \"없음\"으로 바뀌어요.")
        }
    }
}

private struct GroupingRow<Item: NamedGrouping, Extra: View>: View {
    let item: Item
    let count: Int
    let save: (Item) -> Void
    let remove: () -> Void
    @ViewBuilder let extra: (Binding<Item>) -> Extra
    @State private var draft: Item?
    @FocusState private var isFocused: Bool

    var body: some View {
        let current = Binding(get: { draft ?? item }, set: { draft = $0 })
        HStack(spacing: 10) {
            extra(current)
            TextField("이름", text: current.name).labelsHidden().textFieldStyle(.plain)
            Text("구독 \(count)개").foregroundStyle(.secondary)
            Button("지우기", systemImage: "trash", action: remove)
                .labelStyle(.iconOnly).buttonStyle(.borderless).help("지우기")
        }
        .focused($isFocused)
        .onSubmit(commit)
        .onChange(of: isFocused) { if !isFocused { commit() } }
        .onDisappear(perform: commit)
        // 색 고르기는 포커스를 옮기지 않아서 손을 멈추면 저장한다.
        .task(id: draft) {
            guard draft != nil, !isFocused else { return }
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { commit() }
        }
    }

    private func commit() {
        guard let draft else { return }
        self.draft = nil
        let isBlank = draft.name.trimmingCharacters(in: .whitespaces).isEmpty
        if !isBlank, draft != item { save(draft) }
    }
}
