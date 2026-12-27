import DuesData
import SwiftUI

struct ChartMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var navigation = model.navigation
        CapsuleMenu(
            label: "차트", selection: $navigation.chart,
            options: [(.year, "월별"), (.category, "카테고리")])
    }
}
