import SwiftUI

struct YearMenu: View {
    @Environment(AppModel.self) private var model
    var isPlain = false

    var body: some View {
        @Bindable var stats = model.stats
        CapsuleMenu(
            label: "연도", selection: $stats.year, options: stats.years.map { ($0, String($0)) },
            isPlain: isPlain
        )
        .fontDesign(.rounded)
    }
}
