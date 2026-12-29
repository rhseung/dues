import DuesCore
import SwiftUI

struct YearRadar: View {
    @Environment(AppModel.self) private var model
    let spending: YearlySpending
    let size: CGSize
    /// 고른 달. 0이 1월이다.
    @Binding var selected: Int?

    private var radius: CGFloat {
        min(size.height / 2 - Metrics.radarInset, size.width / 2 - Metrics.radarInset - 6)
    }

    var body: some View {
        ZStack {
            grid.stroke(.primary.opacity(0.1), lineWidth: 1)
            if !isEmpty {
                area.fill(
                    RadialGradient(
                        colors: [Color.spending.opacity(0.3), Color.spending.opacity(0.7)],
                        center: .center, startRadius: 0, endRadius: radius))
                area.stroke(Color.spending, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
            ForEach(0..<12, id: \.self) { index in
                marker(index)
            }
            if isEmpty { NoPaymentsPill() }
        }
        .frame(width: size.width, height: size.height)
        .contentShape(.rect)
        #if os(macOS)
            .overlay { if !isEmpty, let selected { tooltip(selected) } }
            .onContinuousHover { phase in
                guard case .active(let location) = phase else { return selected = nil }
                selected = month(at: location)
            }
        #else
            .onTapGesture { selected = month(at: $0) ?? selected }
            .sensoryFeedback(.selection, trigger: selected)
        #endif
    }

    private var isEmpty: Bool { spending.total.money.minorUnits == 0 }

    private var peak: Int64 { max(1, spending.months.map(\.total.money.minorUnits).max() ?? 1) }

    private func ratio(_ index: Int) -> CGFloat {
        CGFloat(spending.months[index].total.money.minorUnits) / CGFloat(peak)
    }

    private func point(_ index: Int, _ distance: CGFloat) -> CGPoint {
        let angle = Double(index) * .pi / 6 - .pi / 2
        return CGPoint(
            x: size.width / 2 + cos(angle) * distance, y: size.height / 2 + sin(angle) * distance)
    }

    private func month(at location: CGPoint) -> Int? {
        let (x, y) = (location.x - size.width / 2, location.y - size.height / 2)
        guard hypot(x, y) < radius + 28 else { return nil }
        let turns = (atan2(y, x) + .pi / 2) / (.pi / 6)
        return (Int(turns.rounded()) + 12) % 12
    }

    private var grid: Path {
        Path { path in
            for ring in 1...4 {
                let distance = radius * CGFloat(ring) / 4
                path.addEllipse(
                    in: CGRect(
                        x: size.width / 2 - distance, y: size.height / 2 - distance,
                        width: distance * 2, height: distance * 2))
            }
            for index in 0..<12 {
                path.move(to: CGPoint(x: size.width / 2, y: size.height / 2))
                path.addLine(to: point(index, radius))
            }
        }
    }

    private var area: Path {
        Path { path in
            path.addLines((0..<12).map { point($0, radius * ratio($0)) })
            path.closeSubpath()
        }
    }

    private func marker(_ index: Int) -> some View {
        let isCurrent = spending.months[index].month == model.today.yearMonth
        let isActive = selected == index
        return ZStack {
            if !isEmpty {
                Circle()
                    .fill(isActive ? Color.spending : isCurrent ? .primary : .secondary)
                    .strokeBorder(.primary, lineWidth: isActive ? 2.5 : 0)
                    .frame(width: isActive ? 15 : isCurrent ? 8 : 5)
                    .position(point(index, radius * ratio(index)))
            }
            Text(YearMonth.name(ofMonth: index))
                .font(.chartLabel.weight(isCurrent || isActive ? .bold : .medium))
                .foregroundStyle(isActive || isCurrent ? .primary : .secondary)
                .position(point(index, radius + 18))
        }
        .accessibilityElement()
        .accessibilityLabel(YearMonth.name(ofMonth: index))
        .accessibilityValue(model.text(spending.months[index].total.money))
    }

    #if os(macOS)
        private func tooltip(_ index: Int) -> some View {
            let month = spending.months[index]
            let anchor = point(index, radius * ratio(index))
            return VStack(alignment: .leading, spacing: 2) {
                Text(YearMonth.name(ofMonth: index)).font(.system(size: 12, weight: .bold))
                Text(model.compactText(month.total.money))
                    .font(.system(size: 15, design: .rounded)).foregroundStyle(.secondary)
                if let largest = month.largest,
                    let subscription = model.library.subscription(largest.subscriptionID)
                {
                    HStack(spacing: 6) {
                        ServiceIconView(icon: subscription.icon, name: subscription.name, size: 16)
                        Text(subscription.name).bold().lineLimit(1)
                        Text(model.compactText(largest.price)).foregroundStyle(.secondary)
                            .fontDesign(.rounded)
                    }
                    .font(.system(size: 11))
                    .padding(.top, 5)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: 180, alignment: .leading)
            .background(Color.sheet, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.hairline) }
            .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
            .position(
                x: anchor.x + (anchor.x > size.width / 2 ? -104 : 104),
                y: min(max(anchor.y, 46), size.height - 46)
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    #endif
}
