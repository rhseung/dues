import DuesData
import SwiftUI

/// 고른 카테고리가 늘 맨 위의 화살표 아래로 돌아온다.
struct CategoryDonut: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let spending: YearlySpending
    /// 바깥의 가는 원과 화살표까지 넣은 크기.
    let diameter: CGFloat
    /// 고른 카테고리의 자리.
    @Binding var selected: Int
    @State private var turn = 0.0

    private static let margin: CGFloat = 26

    private struct Slice {
        let start: Double
        let length: Double
        var middle: Double { start + length / 2 }
    }

    var body: some View {
        let width = Metrics.donutWidth
        let ring = diameter - Self.margin * 2 - width
        ZStack {
            Circle().strokeBorder(.primary.opacity(0.12))
                .frame(width: diameter - 24, height: diameter - 24)
            if spending.categories.isEmpty {
                Circle().stroke(.primary.opacity(0.07), lineWidth: width)
                    .frame(width: ring, height: ring)
                NoPaymentsPill()
            } else {
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                    .offset(y: 7 - diameter / 2)
                    .accessibilityHidden(true)
                chart(ring: ring, width: width)
                center
            }
        }
        .frame(width: diameter, height: diameter)
    }

    private func chart(ring: CGFloat, width: CGFloat) -> some View {
        // 둥근 끝이 조각 밖으로 반지름만큼 나와서, 그만큼 줄여야 옆 조각과 겹치지 않는다.
        let cap = width / (.pi * ring)
        let gap = cap + 4 / (.pi * ring)
        let slices = slices(atLeast: gap + 0.004)
        let target = -(slices.indices.contains(index) ? slices[index].middle : 0)
        return ZStack {
            ForEach(Array(slices.enumerated()), id: \.offset) { position, slice in
                let share = spending.categories[position]
                Circle()
                    .trim(from: slice.start + gap / 2, to: slice.start + slice.length - gap / 2)
                    .stroke(
                        model.categoryColor(share).opacity(position == index ? 1 : 0.4),
                        style: StrokeStyle(lineWidth: width, lineCap: .round)
                    )
                    .accessibilityElement()
                    .accessibilityLabel(model.categoryName(share))
                    .accessibilityValue(
                        "\(model.text(share.total.money)), \(share.percent(of: spending))%"
                    )
                    .accessibilityAddTraits(
                        position == index ? [.isButton, .isSelected] : .isButton
                    )
                    .accessibilityAction { selected = position }
            }
        }
        .frame(width: ring, height: ring)
        .rotationEffect(.degrees(turn * 360 - 90))
        .frame(width: diameter, height: diameter)
        .contentShape(.circle)
        .onTapGesture { location in
            if let hit = hit(at: location, slices) { selected = hit }
        }
        .onAppear { turn = target }
        .onChange(of: target) {
            // 가까운 쪽으로 돈다. 값만 바꾸면 거의 한 바퀴를 돌아가기도 한다.
            let step = (target - turn).remainder(dividingBy: 1)
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) { turn += step }
        }
        #if os(iOS)
            .sensoryFeedback(.selection, trigger: selected)
        #endif
    }

    @ViewBuilder private var center: some View {
        let share = spending.categories[index]
        VStack(spacing: 2) {
            Text(model.categoryName(share)).font(.chartTitle)
            Text(model.compactText(share.total.money)).font(.chartAmount)
            Text("\(share.percent(of: spending))%")
                .font(.panelNote).fontDesign(.rounded).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(width: diameter * 0.5)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var index: Int { spending.categories.indices.contains(selected) ? selected : 0 }

    /// 아주 작은 카테고리도 보이고 눌리도록 가장 짧은 길이를 정해 둔다.
    private func slices(atLeast minimum: Double) -> [Slice] {
        let amounts = spending.categories.map { Double($0.total.money.minorUnits) }
        let total = max(amounts.reduce(0, +), 1)
        let lengths = amounts.map { max($0 / total, minimum) }
        let sum = lengths.reduce(0, +)
        var start = 0.0
        return lengths.map { length in
            defer { start += length / sum }
            return Slice(start: start, length: length / sum)
        }
    }

    /// 가운데 글자를 누르면 `nil`.
    private func hit(at point: CGPoint, _ slices: [Slice]) -> Int? {
        let (x, y) = (point.x - diameter / 2, point.y - diameter / 2)
        guard hypot(x, y) > diameter / 4 else { return nil }
        let angle = atan2(x, -y) / (2 * .pi) - turn
        let position = angle - angle.rounded(.down)
        return slices.firstIndex { position <= $0.start + $0.length }
    }
}

struct CategoryDots: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let selected: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(spending.categories.enumerated()), id: \.offset) { index, share in
                Circle()
                    .fill(index == selected ? model.categoryColor(share) : .primary.opacity(0.25))
                    .frame(width: 8, height: 8)
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
