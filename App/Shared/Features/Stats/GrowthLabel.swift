import DuesData
import SwiftUI

struct GrowthLabel: View {
    let percent: Int

    var body: some View {
        Text(percent > 0 ? "↑ \(percent)%" : percent < 0 ? "↓ \(-percent)%" : "변화 없음")
            .fontDesign(.rounded)
            .foregroundStyle(percent > 0 ? Color.increase : .secondary)
            .help("지난해보다")
            .accessibilityLabel("지난해보다 \(percent)퍼센트")
    }
}
