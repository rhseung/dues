import SwiftUI

extension Color {
    static let window = Color(light: "FFFFFF", dark: "2B2B2D")
    static let sheet = Color(light: "F6F6F8", dark: "323235")
    static let group = Color(light: "FFFFFF", dark: "3A3A3D")
    static let card = Color(light: "F2F2F4", dark: "3A3A3D")
    static let cell = Color(light: "F2F2F4", dark: "38383B")
    static let control = Color(light: "E8E8ED", dark: "45454A")
    static let field = Color(light: "F2F2F4", dark: "242426")
    static let hairline = Color.primary.opacity(0.08)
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

/// 디자인의 둥근 묶음 상자.
struct GroupPanel<Content: View>: View {
    var radius: CGFloat = Metrics.panelRadius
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
        .padding(.horizontal, 14)
        .panelBackground(radius: radius)
    }
}

extension View {
    func panelBackground(radius: CGFloat = Metrics.panelRadius) -> some View {
        background(Color.group, in: .rect(cornerRadius: radius))
            .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(Color.hairline) }
    }
}

extension View {
    /// `PanelRow` 안에 놓는 메뉴.
    func panelMenu() -> some View { compactMenu().padding(.trailing, -Metrics.menuInset) }
}

struct PanelRow<Content: View>: View {
    let label: String
    var icon: String?
    var height: CGFloat = Metrics.rowHeight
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
        .frame(minHeight: height)
    }
}

extension Metrics {
    static let swatchColumns = Array(
        repeating: GridItem(.fixed(swatch), spacing: swatchSpacing), count: 6)
    static let swatchGridWidth = swatch * 6 + swatchSpacing * 5
}
