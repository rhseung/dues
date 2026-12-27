import DuesCore
import SwiftUI

struct YearMenu: View {
    @Environment(AppModel.self) private var model
    var isPlain = false

    var body: some View {
        @Bindable var navigation = model.navigation
        CapsuleMenu(
            label: "연도",
            selection: Binding(
                get: { model.shownYear }, set: { navigation.statsYear = $0 }),
            options: model.statsYears.map { ($0, String($0)) }, isPlain: isPlain
        )
        .fontDesign(.rounded)
    }
}
