import Charts
import DuesData
import SwiftUI

struct CategoryDonut: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    @State private var angle: Double?

    var body: some View {
        let selected = selection
        Chart(spending.categories, id: \.self) { share in
            SectorMark(
                angle: .value("지출", Double(share.total.money.minorUnits)),
                innerRadius: .ratio(share == selected ? 0.8 : 0.84),
                outerRadius: .ratio(share == selected ? 1 : 0.97), angularInset: 3
            )
            .cornerRadius(6)
            .foregroundStyle(color(share).opacity(share == selected ? 1 : 0.45))
            .accessibilityLabel(name(share))
            .accessibilityValue("\(model.text(share.total.money)), \(share.percent(of: spending))%")
        }
        .chartAngleSelection(value: $angle)
        .chartLegend(.hidden)
        .chartBackground { _ in
            if let selected {
                VStack(spacing: 3) {
                    Text(name(selected)).font(.system(size: 17, weight: .bold))
                    Text(
                        "\(model.compactText(selected.total.money)) · \(selected.percent(of: spending))%"
                    )
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 210, height: 210)
        .frame(maxHeight: .infinity)
    }

    private var selection: CategorySpending? {
        guard let angle else { return spending.categories.first }
        var passed = 0.0
        return spending.categories.first {
            passed += Double($0.total.money.minorUnits)
            return angle <= passed
        }
    }

    private func name(_ share: CategorySpending) -> String {
        model.library.category(share.categoryID)?.name ?? "카테고리 없음"
    }

    private func color(_ share: CategorySpending) -> Color {
        Color(hex: model.library.category(share.categoryID)?.colorHex ?? "8E8E93")
    }
}
