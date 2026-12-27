import DuesCore
import SwiftUI

extension AppModel {
    var statsYears: [Int] {
        let first = visibleSubscriptions.map(\.startDay.year).min() ?? today.year
        return Array((min(first, today.year)...today.year + 1).reversed())
    }

    func categoryName(_ share: CategorySpending) -> String {
        library.category(share.categoryID)?.name ?? "카테고리 없음"
    }

    func categoryColor(_ share: CategorySpending) -> Color {
        Color(hex: library.category(share.categoryID)?.colorHex ?? "8E8E93")
    }
}

extension YearlySpending {
    /// 그해에 한 번이라도 결제하는 구독 수.
    var subscriptionCount: Int {
        categories.reduce(into: Set<UUID>()) { $0.formUnion($1.subscriptionIDs) }.count
    }
}

extension AppModel {
    var shownYear: Int { navigation.statsYear ?? today.year }

    /// 통계 바탕에 번지는 색. 보고 있는 것의 색이 먼저 온다.
    func bleedColors(_ spending: YearlySpending, category: Int?) -> [Color] {
        var colors = spending.categories.map(categoryColor)
        guard !colors.isEmpty else { return [] }
        if let category, colors.indices.contains(category) {
            colors.insert(colors.remove(at: category), at: 0)
        } else {
            colors.insert(.spending, at: 0)
        }
        return colors
    }
}
