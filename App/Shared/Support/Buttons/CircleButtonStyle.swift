import SwiftUI

struct CircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: Metrics.barButton * 0.37, weight: .semibold))
            .frame(width: Metrics.barButton, height: Metrics.barButton)
            .glassEffect(.regular.interactive(), in: .circle)
            .contentShape(.circle)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
