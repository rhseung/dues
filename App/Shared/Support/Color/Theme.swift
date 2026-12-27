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
