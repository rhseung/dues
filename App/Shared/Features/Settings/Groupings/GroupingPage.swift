import SwiftUI

struct GroupingPage<Item: NamedGrouping, Extra: View>: View {
    let items: [Item]
    let addLabel: LocalizedStringResource
    let footer: LocalizedStringResource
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
                Button {
                    save(add())
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus").frame(width: 18)
                        Text(addLabel)
                    }
                }
                .buttonStyle(.borderless)
            } footer: {
                Text(footer)
            }
            .settingsRows()
        }
        .removalDialog($removing, count: count, remove: remove)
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
            TextField(.fieldName, text: DefaultNames.binding(current.name)).labelsHidden()
                .textFieldStyle(.plain)
            Text(.commonSubscriptionCount(count)).foregroundStyle(.secondary)
            Button(.commonDelete, systemImage: "trash", action: remove)
                .labelStyle(.iconOnly).buttonStyle(.borderless).help(.commonDelete)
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
