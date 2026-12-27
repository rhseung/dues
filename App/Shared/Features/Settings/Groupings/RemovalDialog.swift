import DuesData
import SwiftUI

extension View {
    /// 구독이 쓰는 항목을 지우기 전에 한 번 더 묻는다.
    func removalDialog<Item: NamedGrouping>(
        _ item: Binding<Item?>, count: (UUID) -> Int, remove: @escaping (UUID) -> Void
    ) -> some View {
        confirmationDialog(
            "\(item.wrappedValue?.name ?? "")을(를) 지울까요?",
            isPresented: Binding(
                get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
        ) {
            Button("지우기", role: .destructive) { if let id = item.wrappedValue?.id { remove(id) } }
            Button("취소", role: .cancel) {}
        } message: {
            Text("구독 \(item.wrappedValue.map { count($0.id) } ?? 0)개는 지워지지 않고 \"없음\"으로 바뀌어요.")
        }
    }
}
