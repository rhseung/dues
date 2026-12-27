import SwiftUI

/// 디자인의 둥근 묶음 상자.
struct GroupPanel<Content: View>: View {
    var radius: CGFloat = Metrics.panelRadius
    var fill = Color.group
    var border = Color.hairline
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id {
                        Rectangle().fill(Color.hairline).frame(height: 1)
                    }
                    row
                }
            }
        }
        .padding(.horizontal, Spacing.card)
        .panelBackground(radius: radius, fill: fill, border: border)
    }
}

extension View {
    func panelBackground(
        radius: CGFloat = Metrics.panelRadius, fill: Color = .group, border: Color = .hairline
    ) -> some View {
        background(fill, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(border) }
    }

    /// 카드의 한 줄. 버튼이나 설명이 있어 줄이 커져도 위아래 여백은 같다.
    func panelRow() -> some View {
        padding(.vertical, 8).frame(minHeight: Metrics.rowHeight)
    }

    /// 아이콘과 두 줄 글이 있는 카드의 한 줄.
    func tallPanelRow() -> some View { frame(height: Metrics.tallRow) }
}

extension View {
    /// `PanelRow` 안에 놓는 메뉴.
    func panelMenu() -> some View { compactMenu().padding(.trailing, -Metrics.menuInset) }
}
