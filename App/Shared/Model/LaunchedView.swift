import SwiftUI

struct LaunchedView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        if let model = Launch.shared.model {
            content.environment(model).environment(model.settings)
        } else {
            ContentUnavailableView(
                .alertLaunchTitle, systemImage: "externaldrive.badge.exclamationmark",
                description: Text(Launch.shared.failure ?? "")
            )
            .frame(minWidth: 320, minHeight: 260)
        }
    }
}
