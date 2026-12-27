import SwiftUI

struct PillButtonStyle: ButtonStyle {
    var isProminent = false
    var height = Metrics.barButton
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.barButton)
            .foregroundStyle(isProminent ? AnyShapeStyle(Color.window) : AnyShapeStyle(.primary))
            .padding(.horizontal, height * 0.38)
            .frame(height: height)
            .background(isProminent ? Color.primary : .clear, in: .capsule)
            .glassEffect(isProminent ? .identity : .regular.interactive(), in: .capsule)
            .contentShape(.capsule)
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.6 : 1)
    }
}
