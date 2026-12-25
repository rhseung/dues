import DuesData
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

struct GrowthLabel: View {
    let percent: Int

    var body: some View {
        Text(percent > 0 ? "↑ \(percent)%" : percent < 0 ? "↓ \(-percent)%" : "변화 없음")
            .fontDesign(.rounded)
            .foregroundStyle(percent > 0 ? Color.increase : .secondary)
            .help("지난해보다")
            .accessibilityLabel("지난해보다 \(percent)퍼센트")
    }
}

struct NoPaymentsPill: View {
    var body: some View {
        Text("결제가 없어요")
            .font(.panelNote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .frame(height: Metrics.monthPillHeight - 4)
            .background(Color.card, in: .capsule)
    }
}

struct MissingRatesLabel: View {
    let total: Total

    var body: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        Label("\(codes) 환율이 없어 합계에서 빠졌어요", systemImage: "exclamationmark.triangle")
            .font(.panelNote.weight(.medium))
            .foregroundStyle(Color.increase)
            .frame(height: Metrics.monthPillHeight)
    }
}
