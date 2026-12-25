import SwiftUI

extension View {
    /// 스크롤 막대를 없애고, 내용이 더 남은 쪽 가장자리를 흐리게 한다.
    ///
    /// 막대는 시스템 설정이 "항상"이면 자리를 차지해 내용을 옆으로 민다.
    /// `.hidden`은 마우스를 연결하면 다시 보여서 `.never`를 쓴다.
    func fadingScroll(_ edges: Edge.Set = .vertical) -> some View {
        modifier(FadingScroll(edges: edges))
    }
}

private struct FadingScroll: ViewModifier {
    let edges: Edge.Set
    @State private var hidden = Hidden()

    private nonisolated static let length: CGFloat = 24

    /// 가장자리를 흐리게 할 정도. 0이면 더 볼 내용이 없고 1이면 끝이 완전히 투명하다.
    private struct Hidden: Equatable {
        var top: CGFloat = 0
        var bottom: CGFloat = 0
    }

    func body(content: Content) -> some View {
        content
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: Hidden.self) { geometry in
                let above = geometry.contentOffset.y + geometry.contentInsets.top
                let below =
                    geometry.contentSize.height + geometry.contentInsets.bottom
                    - geometry.contentOffset.y - geometry.containerSize.height
                return Hidden(
                    top: edges.contains(.top) ? Self.fraction(above) : 0,
                    bottom: edges.contains(.bottom) ? Self.fraction(below) : 0)
            } action: { _, new in
                hidden = new
            }
            .mask {
                VStack(spacing: 0) {
                    edge(hidden.top, from: .top, to: .bottom)
                    Rectangle()
                    edge(hidden.bottom, from: .bottom, to: .top)
                }
                .ignoresSafeArea()
            }
    }

    private nonisolated static func fraction(_ distance: CGFloat) -> CGFloat {
        min(max(distance / length, 0), 1)
    }

    private func edge(_ amount: CGFloat, from: UnitPoint, to: UnitPoint) -> some View {
        LinearGradient(
            colors: [.black.opacity(1 - amount), .black], startPoint: from, endPoint: to
        )
        .frame(height: Self.length)
    }
}
