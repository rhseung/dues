import DuesCore
import SwiftUI

struct CategorySettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let categories = model.library.categories
        GroupingPage(
            items: categories, addLabel: .categoriesAdd,
            footer: .categoriesNote,
            count: { id in model.library.subscriptions.count { $0.categoryID == id } },
            add: {
                DuesCore.Category(
                    id: UUID(), name: String(localized: .categoriesNewName), colorHex: "7C6CF6",
                    order: (categories.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removeCategory(id) } },
            extra: { item in
                ColorSwatch(label: .colorChange, hex: item.colorHex)
            })
    }
}
