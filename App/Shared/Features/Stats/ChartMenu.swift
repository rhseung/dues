import SwiftUI

struct ChartMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var navigation = model.navigation
        CapsuleMenu(
            label: .statsChart, selection: $navigation.chart,
            options: [(.year, Text(.statsByMonth)), (.category, Text(.fieldCategory))])
    }
}
