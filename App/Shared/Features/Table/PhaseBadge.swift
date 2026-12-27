import DuesData
import SwiftUI

struct PhaseBadge: View {
    let phase: Subscription.Phase

    var body: some View {
        Text(phase.label)
            .font(.tableBadge)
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
