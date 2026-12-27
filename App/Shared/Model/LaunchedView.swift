import DuesData
import SwiftUI

struct LaunchedView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        if let model = Launch.shared.model {
            content.environment(model).environment(model.settings)
        } else {
            ContentUnavailableView(
                "데이터를 열 수 없어요", systemImage: "externaldrive.badge.exclamationmark",
                description: Text(Launch.shared.failure ?? "")
            )
            .frame(minWidth: 320, minHeight: 260)
        }
    }
}
