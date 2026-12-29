import DuesCore
import SwiftUI

struct DayCell: View {
    let day: CalendarDay
    let subscriptions: [Subscription]
    let isToday: Bool
    let style: CalendarStyle
    let open: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: open) {
            ZStack {
                RoundedRectangle(cornerRadius: style.radius).fill(Color.cell)
                if let first = subscriptions.first {
                    RoundedRectangle(cornerRadius: style.radius)
                        .fill(first.accent.opacity(0.28))
                }
                if isHovered {
                    RoundedRectangle(cornerRadius: style.radius).fill(.primary.opacity(0.06))
                }
                // 로고가 커서 숫자와 겹치면 숫자가 아래에 깔려야 한다.
                Text("\(day.day)")
                    .font(.system(size: style.numberSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.trailing, style.numberInset + 3)
                    .padding(.bottom, style.numberInset)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                GeometryReader { proxy in
                    icons(limit: proxy.size.width < 92 ? 2 : 3, in: proxy.size)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: style.radius).strokeBorder(
                        .primary.opacity(0.6), lineWidth: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
    }

    @ViewBuilder private func icons(limit: Int, in cell: CGSize) -> some View {
        let size = style.iconSize(cell, min(subscriptions.count, limit))
        let shown = subscriptions.count > limit ? limit - 1 : limit
        if !subscriptions.isEmpty {
            HStack(spacing: -size * 0.375) {
                ForEach(subscriptions.prefix(shown)) {
                    ServiceIconView(icon: $0.icon, name: $0.name, size: size)
                }
                if subscriptions.count > shown {
                    Text("+\(subscriptions.count - shown)")
                        .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                        .frame(width: size, height: size)
                        .background(Color.control, in: .circle)
                }
            }
        }
    }

    private var label: String {
        let names = subscriptions.map(\.name).joined(separator: ", ")
        return [
            isToday ? String(localized: .dateToday) : nil, day.longText,
            names.isEmpty ? nil : String(localized: .calendarDayPayments(names)),
        ].compactMap(\.self).joined(separator: ", ")
    }
}
