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
                icons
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

    @ViewBuilder private var icons: some View {
        if !subscriptions.isEmpty {
            HStack(spacing: -9) {
                ForEach(subscriptions.prefix(subscriptions.count > 2 ? 1 : 2)) {
                    ServiceIconView(icon: $0.icon, name: $0.name, size: 24)
                }
                if subscriptions.count > 2 {
                    Text("+\(subscriptions.count - 1)")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(Color.control, in: .circle)
                }
            }
            .offset(x: -5)
        }
    }

    private var label: String {
        let names = subscriptions.map(\.name).joined(separator: ", ")
        let prefix = (isToday ? "오늘, " : "") + day.longText
        return names.isEmpty ? prefix : "\(prefix), \(names) 결제"
    }
}
