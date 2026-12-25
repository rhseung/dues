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

/// 통계 화면의 바탕. 첫 색이 차트 뒤에서 가장 크게 번진다.
struct ColorBleed: View {
    let colors: [Color]

    private static let spots: [(center: UnitPoint, size: CGSize, opacity: Double)] = [
        (UnitPoint(x: 0.5, y: 0.32), CGSize(width: 1.3, height: 0.62), 0.5),
        (UnitPoint(x: 1, y: 0.55), CGSize(width: 0.9, height: 0.42), 0.3),
        (UnitPoint(x: 0, y: 0.62), CGSize(width: 0.9, height: 0.42), 0.26),
        (UnitPoint(x: 0.6, y: 0.95), CGSize(width: 1.2, height: 0.4), 0.3),
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(zip(Self.spots, colors).enumerated()), id: \.offset) { _, pair in
                let (spot, color) = pair
                EllipticalGradient(colors: [color.opacity(spot.opacity), color.opacity(0)])
                    .frame(
                        width: proxy.size.width * spot.size.width,
                        height: proxy.size.height * spot.size.height
                    )
                    .position(
                        x: proxy.size.width * spot.center.x, y: proxy.size.height * spot.center.y)
            }
        }
        .background(Color.page)
        .animation(.smooth, value: colors)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
