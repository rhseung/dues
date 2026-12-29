import SwiftUI

struct PanelRow<Content: View>: View {
    let label: LocalizedStringResource
    var icon: String?
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) {
            if let icon {
                Image(systemName: icon).foregroundStyle(.secondary).frame(width: Metrics.rowIcon)
                    .accessibilityHidden(true)
            }
            Text(label).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            content
        }
        .panelRow()
    }
}
