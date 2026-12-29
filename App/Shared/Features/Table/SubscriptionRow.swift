import DuesCore
import DuesFeatures
import SwiftUI

extension View {
    @ViewBuilder
    func column(_ column: SubscriptionColumn) -> some View {
        if let width = column.width {
            frame(width: width, alignment: column.alignment)
        } else {
            frame(maxWidth: .infinity, alignment: column.alignment)
        }
    }
}

struct SubscriptionRow: View {
    @Environment(AppModel.self) private var model
    let row: SubscriptionItem
    let isSelected: Bool
    let open: () -> Void
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.tableRadius)
        Button(action: open) {
            HStack(spacing: SubscriptionColumn.spacing) {
                HStack(spacing: 10) {
                    ServiceIconView(
                        icon: row.subscription.icon, name: row.name, size: Metrics.tableIcon)
                    ViewThatFits(in: .horizontal) {
                        nameAndPeople(Text(.editorPeopleCount(row.subscription.people)))
                        nameAndPeople(Text(row.subscription.people, format: .number))
                    }
                }
                .column(.name)
                Text(model.text(row.price))
                    .fontWeight(.medium).fontDesign(.rounded).monospacedDigit()
                    .lineLimit(1)
                    .column(.amount)
                Text(row.cycle)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .column(.cycle)
                Text(row.next?.longText ?? String(localized: .commonNone))
                    .foregroundStyle(row.next == nil ? .secondary : .primary)
                    .column(.next)
                HStack(spacing: 6) {
                    Circle().fill(Color(hex: row.categoryColorHex)).frame(width: 7, height: 7)
                    Text(row.category).foregroundStyle(.secondary).lineLimit(1)
                }
                .column(.category)
                PhaseBadge(phase: row.phase).column(.phase)
            }
            .font(.panel)
            .opacity(row.phase == .active || row.phase == .trial ? 1 : 0.6)
            .padding(.horizontal, 14)
            .frame(height: Metrics.tableRow)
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

    private func nameAndPeople(_ people: Text) -> some View {
        HStack(spacing: 10) {
            Text(row.name).fontWeight(.semibold).lineLimit(1)
            if row.subscription.people > 1 {
                Label {
                    people
                } icon: {
                    Image(systemName: "person.2.fill")
                }
                .font(.panelCaption.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize()
                .accessibilityLabel(Text(.editorPeopleCount(row.subscription.people)))
                .help(.tableSharedHelp(row.subscription.people))
            }
        }
    }
}
