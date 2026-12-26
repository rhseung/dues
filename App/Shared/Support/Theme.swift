import SwiftUI

extension Color {
    static let window = Color(light: "FFFFFF", dark: "2B2B2D")
    static let sheet = Color(light: "F6F6F8", dark: "323235")
    /// 유리 시트와 번진 색 위에 놓이는 카드. 불투명하게 칠하면 뒤의 색이 가려진다.
    static let group = Color(light: "FFFFFF", dark: "FFFFFF", opacity: (0.62, 0.07))
    static let card = Color(light: "F2F2F4", dark: "3A3A3D")
    static let cell = Color(light: "F2F2F4", dark: "38383B")
    static let control = Color(light: "E8E8ED", dark: "45454A")
    static let field = Color(light: "F2F2F4", dark: "242426")
    static let hairline = Color.primary.opacity(0.08)
    /// 유리 위에 놓는 단추의 바탕.
    static let chip = Color.primary.opacity(0.1)
    /// 유리 위에서 지금 고른 보기의 바탕. 다크 모드의 유리에서는 `chip`만큼 옅으면 보이지 않는다.
    static let selectedMode = Color(light: "000000", dark: "FFFFFF", opacity: (0.1, 0.18))
    static let page = Color(light: "F1F1F5", dark: "262628")
    static let spending = Color(hex: "FF7A5C")
    static let increase = Color(light: "B85A12", dark: "E8893A")

    init(hex: String) { self.init(platform: PlatformColor(hex: hex)) }
}

extension PlatformColor {
    /// 읽을 수 없는 값은 회색으로 보인다.
    nonisolated convenience init(hex: String) {
        let value = Int(hex, radix: 16) ?? 0x8E8E93
        self.init(
            red: CGFloat(value >> 16 & 0xFF) / 255, green: CGFloat(value >> 8 & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255)
    }

    /// 이 색 위에 얹을 글자색.
    var readableForeground: Color {
        guard let (red, green, blue) = components else { return .white }
        func linear(_ part: CGFloat) -> CGFloat {
            part <= 0.03928 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        return luminance > 0.36 ? Color.black.opacity(0.85) : .white
    }
}

/// 카드가 있는 화면이 함께 쓰는 간격.
enum Spacing {
    /// 시트와 팝오버의 바깥 여백.
    static let edge: CGFloat = 16
    /// 카드 안쪽의 좌우 여백.
    static let card: CGFloat = 14
    /// 카드와 카드 사이.
    static let between: CGFloat = 10
}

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

struct PanelRow<Content: View>: View {
    let label: String
    var icon: String?
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) {
            if let icon {
                Image(systemName: icon).foregroundStyle(.secondary).frame(width: Metrics.rowIcon)
                    .accessibilityHidden(true)
            }
            Text(label).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            content
        }
        .panelRow()
    }
}

extension Metrics {
    static let swatchColumns = Array(
        repeating: GridItem(.fixed(swatch), spacing: swatchSpacing), count: 6)
    static let swatchGridWidth = swatch * 6 + swatchSpacing * 5
}
