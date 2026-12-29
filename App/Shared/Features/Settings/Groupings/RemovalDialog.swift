import SwiftUI

extension View {
    /// 구독이 쓰는 항목을 지우기 전에 한 번 더 묻는다.
    func removalDialog<Item: NamedGrouping>(
        _ item: Binding<Item?>, count: (UUID) -> Int, remove: @escaping (UUID) -> Void
    ) -> some View {
        confirmationDialog(
            .groupingDeleteTitle(DefaultNames.shown(item.wrappedValue?.name ?? "")),
            isPresented: Binding(
                get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
        ) {
            Button(.commonDelete, role: .destructive) {
                if let id = item.wrappedValue?.id { remove(id) }
            }
            Button(.commonCancel, role: .cancel) {}
        } message: {
            Text(.groupingDeleteMessage(item.wrappedValue.map { count($0.id) } ?? 0))
        }
    }
}
