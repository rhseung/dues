import DuesCore
import SwiftUI

struct ListSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let lists = model.library.lists
        GroupingPage(
            items: lists, addLabel: .listsAdd,
            footer: .listsNote(String(localized: Device.mainScreen)),
            count: { id in model.library.subscriptions.count { $0.listID == id } },
            add: {
                SubscriptionList(
                    id: UUID(), name: String(localized: .listsNewName),
                    order: (lists.last?.order ?? 0) + 1)
            },
            save: { item in model.perform { try $0.save(item) } },
            remove: { id in model.perform { try $0.removeList(id) } },
            extra: { _ in EmptyView() })
    }
}
