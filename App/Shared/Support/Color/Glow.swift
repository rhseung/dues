import SwiftUI

/// 시트 위쪽에서 번지는 서비스의 색.
struct Glow: View {
    let color: Color

    var body: some View {
        EllipticalGradient(
            stops: [
                .init(color: color.opacity(0.55), location: 0),
                .init(color: color.opacity(0.28), location: 0.45),
                .init(color: .clear, location: 1),
            ],
            center: UnitPoint(x: 0.5, y: 0.12), endRadiusFraction: 0.62
        )
        .animation(.smooth, value: color)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
