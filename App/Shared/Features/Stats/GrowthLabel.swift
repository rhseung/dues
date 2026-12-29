import SwiftUI

struct GrowthLabel: View {
    let percent: Int

    var body: some View {
        text
            .fontDesign(.rounded)
            .foregroundStyle(percent > 0 ? Color.increase : .secondary)
            .help(.statsVersusLastYear)
            .accessibilityLabel(.statsGrowth(percent))
    }

    private var text: Text {
        if percent == 0 { return Text(.statsNoChange) }
        return Text(verbatim: percent > 0 ? "↑ \(percent)%" : "↓ \(-percent)%")
    }
}
