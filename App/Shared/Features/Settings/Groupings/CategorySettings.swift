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
                ColorSwatch(label: "색 바꾸기", hex: item.colorHex)
            })
    }
}
