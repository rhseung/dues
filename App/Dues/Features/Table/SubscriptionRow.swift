import DuesData
import SwiftUI

extension View {
    @ViewBuilder
    func column(_ column: SubscriptionTable.Column) -> some View {
        if let width = column.width {
            frame(width: width, alignment: column.alignment)
        } else {
            frame(maxWidth: .infinity, alignment: column.alignment)
        }
    }
}

struct SubscriptionRow: View {
    static let height: CGFloat = 44

    @Environment(AppModel.self) private var model
    let row: SubscriptionTable.Row
    let isSelected: Bool
    let open: () -> Void
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: DayCell.radius)
        Button(action: open) {
            HStack(spacing: SubscriptionTable.Column.spacing) {
                HStack(spacing: 10) {
                    ServiceIconView(icon: row.subscription.icon, name: row.name, size: 26)
                    Text(row.name).fontWeight(.semibold).lineLimit(1)
                    if row.subscription.people > 1 {
                        Label("\(row.subscription.people)명", systemImage: "person.2.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                            .fixedSize()
                            .help("\(row.subscription.people)명이 나눠 내고, 금액은 내 부담이에요")
                    }
                }
                .column(.name)
                Text(model.text(row.price))
                    .fontWeight(.medium).fontDesign(.rounded).monospacedDigit()
                    .lineLimit(1)
                    .column(.amount)
                Text(row.cycle).foregroundStyle(.secondary).column(.cycle)
                Text(row.next?.longText ?? "없음")
                    .foregroundStyle(row.next == nil ? .secondary : .primary)
                    .column(.next)
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: row.categoryColor)).frame(width: 7, height: 7)
                    Text(row.category).foregroundStyle(.secondary).lineLimit(1)
                }
                .column(.category)
                PhaseBadge(phase: row.phase).column(.phase)
            }
            .font(.system(size: 13))
            .opacity(row.phase == .active || row.phase == .trial ? 1 : 0.6)
            .padding(.horizontal, 14)
            .frame(height: Self.height)
            .background(Color.cell, in: shape)
            .overlay { if isHovered { shape.fill(.primary.opacity(0.06)) } }
            .overlay {
                if isSelected { shape.strokeBorder(.primary.opacity(0.6), lineWidth: 2) }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
    }
}

struct PhaseBadge: View {
    let phase: Subscription.Phase

    var body: some View {
        Text(phase.label)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(foreground.opacity(0.15), in: .rect(cornerRadius: 7))
    }

    private var foreground: Color {
        switch phase {
        case .active: Color(light: "2F7A2B", dark: "7FCF83")
        case .trial: Color(light: "5B4BD6", dark: "B3A8FF")
        case .ended, .canceled, .archived: .secondary
        }
    }
}
