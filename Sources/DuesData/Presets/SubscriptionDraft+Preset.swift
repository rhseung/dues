import DuesCore
import Foundation

extension SubscriptionDraft {
    /// 서비스의 아이콘과 카테고리를 채운다. 그 이름의 카테고리를 지웠으면 비워 둔다.
    public mutating func fill(from preset: ServicePreset, in library: Library) {
        icon = preset.icon
        categoryID = library.categories.first { $0.name == preset.categoryName }?.id
    }
}
