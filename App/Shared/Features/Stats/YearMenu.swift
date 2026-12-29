import SwiftUI

struct YearMenu: View {
    @Environment(AppModel.self) private var model
    var isPlain = false

    var body: some View {
        @Bindable var stats = model.stats
        CapsuleMenu(
            label: .statsYear, selection: $stats.year,
            options: stats.years.map { ($0, Text(verbatim: String($0))) },
            isPlain: isPlain
        )
        .fontDesign(.rounded)
    }
}
