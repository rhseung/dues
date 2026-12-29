import DuesCore
import DuesFeatures
import SwiftUI

extension StatsModel {
    func name(of share: CategorySpending) -> String {
        category(of: share).map { DefaultNames.shown($0.name) }
            ?? String(localized: .statsNoCategory)
    }

    func color(of share: CategorySpending) -> Color {
        Color(hex: category(of: share)?.colorHex ?? DuesCore.Category.defaultColorHex)
    }

    /// 통계 바탕에 번지는 색. 보고 있는 것의 색이 먼저 온다.
    func bleedColors(_ spending: YearlySpending, category: Int?) -> [Color] {
        var colors = spending.categories.map(color)
        guard !colors.isEmpty else { return [] }
        if let category, colors.indices.contains(category) {
            colors.insert(colors.remove(at: category), at: 0)
        } else {
            colors.insert(.spending, at: 0)
        }
        return colors
    }
}
