import DuesData
import SwiftUI

struct ListSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let lists = model.library.lists
        GroupingPage(
            items: lists, addLabel: "목록 추가",
            footer: "목록은 \(Device.mainScreen) 왼쪽 위 메뉴에서 바꿔 볼 수 있어요.",
            count: { id in model.library.subscriptions.count { $0.listID == id } },
            add: {
                SubscriptionList(id: UUID(), name: "새 목록", order: (lists.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removeList(id) } },
            extra: { _ in EmptyView() })
    }
}
