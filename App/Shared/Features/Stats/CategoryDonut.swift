import Charts
import DuesData
import SwiftUI

struct CategoryDonut: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let diameter: CGFloat
    /// 고른 카테고리의 자리.
    @Binding var selected: Int
    @State private var angle: Double?

    var body: some View {
        ZStack {
            Circle().strokeBorder(.primary.opacity(0.08)).frame(
                width: diameter + 26, height: diameter + 26)
            if spending.categories.isEmpty { placeholder } else { chart }
        }
    }

    private var placeholder: some View {
        ZStack {
            Circle()
                .inset(by: 7)
                .trim(from: 0.03, to: 0.97)
                .stroke(style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotation(.degrees(-90))
                .fill(.primary.opacity(0.07))
            NoPaymentsPill()
        }
        .frame(width: diameter, height: diameter)
    }

    private var chart: some View {
        let selected = selection
        return Chart(spending.categories, id: \.self) { share in
            SectorMark(
                angle: .value("지출", Double(share.total.money.minorUnits)),
                innerRadius: .ratio(share == selected ? 0.8 : 0.84),
                outerRadius: .ratio(share == selected ? 1 : 0.97), angularInset: 3
            )
            .cornerRadius(6)
            .foregroundStyle(model.categoryColor(share).opacity(share == selected ? 1 : 0.45))
            .accessibilityLabel(model.categoryName(share))
            .accessibilityValue("\(model.text(share.total.money)), \(share.percent(of: spending))%")
        }
        .chartAngleSelection(value: $angle)
        .onChange(of: angle) { select(at: angle) }
        // 내비게이션 페이지 안에서는 위의 선택이 짧은 탭에 반응하지 않는다.
        .simultaneousGesture(
            SpatialTapGesture().onEnded { tap in
                if let angle = value(at: tap.location) { select(at: angle) }
            }
        )
        .chartLegend(.hidden)
        .chartBackground { _ in
            if let selected {
                VStack(spacing: 3) {
                    Text(model.categoryName(selected)).font(.chartTitle)
                    HStack(spacing: 8) {
                        Text(model.compactText(selected.total.money))
                        Text("\(selected.percent(of: spending))%")
                    }
                    .font(.panelNote).fontDesign(.rounded).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: diameter, height: diameter)
    }

    private var selection: CategorySpending? {
        let categories = spending.categories
        return categories.indices.contains(selected) ? categories[selected] : categories.first
    }

    /// 가운데 글자를 누르면 `nil`.
    private func value(at point: CGPoint) -> Double? {
        let x = point.x - diameter / 2
        let y = point.y - diameter / 2
        guard hypot(x, y) > diameter / 4 else { return nil }
        let turn = atan2(x, -y) / (2 * .pi)
        let total = spending.categories.reduce(0) { $0 + Double($1.total.money.minorUnits) }
        return (turn < 0 ? turn + 1 : turn) * total
    }

    private func select(at angle: Double?) {
        guard let angle else {
            #if os(macOS)
                selected = 0
            #endif
            return
        }
        var passed = 0.0
        selected =
            spending.categories.firstIndex {
                passed += Double($0.total.money.minorUnits)
                return angle <= passed
            } ?? 0
    }
}
