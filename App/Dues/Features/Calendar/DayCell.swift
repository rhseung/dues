import DuesData
import SwiftUI

struct DayCell: View {
    let day: CalendarDay
    let subscriptions: [Subscription]
    let isToday: Bool
    let open: () -> Void

    static let radius: CGFloat = 12

    @State private var isHovered = false

    var body: some View {
        Button(action: open) {
            ZStack {
                RoundedRectangle(cornerRadius: Self.radius).fill(Color.cell)
                if let first = subscriptions.first {
                    RoundedRectangle(cornerRadius: Self.radius)
                        .fill(Color(hex: first.icon.tint).opacity(0.28))
                }
                if isHovered {
                    RoundedRectangle(cornerRadius: Self.radius).fill(.primary.opacity(0.06))
                }
                GeometryReader { proxy in
                    icons(
                        limit: proxy.size.width < 92 ? 2 : 3, size: Self.iconSize(in: proxy.size)
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Text("\(day.day)")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.trailing, 8)
                    .padding(.bottom, 5)
            }
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: Self.radius).strokeBorder(
                        .primary.opacity(0.6), lineWidth: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
    }

    @ViewBuilder private func icons(limit: Int, size: CGFloat) -> some View {
        let shown = subscriptions.count > limit ? limit - 1 : limit
        if !subscriptions.isEmpty {
            HStack(spacing: -size * 0.375) {
                ForEach(subscriptions.prefix(shown)) {
                    ServiceIconView(icon: $0.icon, name: $0.name, size: size)
                }
                if subscriptions.count > shown {
                    Text("+\(subscriptions.count - shown)")
                        .font(.system(size: size * 0.4, weight: .bold))
                        .frame(width: size, height: size)
                        .background(Color.control, in: .circle)
                }
            }
        }
    }

    private static func iconSize(in cell: CGSize) -> CGFloat {
        24 * min(max(1, min(cell.width / 76, cell.height / 42)), 4 / 3)
    }

    private var label: String {
        let names = subscriptions.map(\.name).joined(separator: ", ")
        let prefix = (isToday ? "오늘, " : "") + day.longText
        return names.isEmpty ? prefix : "\(prefix), \(names) 결제"
    }
}
