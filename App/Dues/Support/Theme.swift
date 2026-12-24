import AppKit
import SwiftUI

extension Color {
    static let accentPurple = Color(hex: "7C6CF6")
    static let sheet = Color(light: "F6F6F8", dark: "323235")
    static let group = Color(light: "FFFFFF", dark: "3A3A3D")
    static let card = Color(light: "F2F2F4", dark: "3A3A3D")
    static let cell = Color(light: "F2F2F4", dark: "38383B")
    static let control = Color(light: "E8E8ED", dark: "45454A")
    static let hairline = Color.primary.opacity(0.08)
    static let increase = Color(light: "B85A12", dark: "E8893A")

    init(hex: String) { self.init(nsColor: NSColor(hex: hex)) }

    init(light: String, dark: String) {
        self.init(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return NSColor(hex: isDark ? dark : light)
            })
    }
}

extension NSColor {
    /// 읽을 수 없는 값은 회색으로 보인다.
    nonisolated convenience init(hex: String) {
        let value = Int(hex, radix: 16) ?? 0x8E8E93
        self.init(
            srgbRed: CGFloat(value >> 16 & 0xFF) / 255, green: CGFloat(value >> 8 & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }

    var hex: String {
        guard let color = usingColorSpace(.sRGB) else { return "8E8E93" }
        let parts = [color.redComponent, color.greenComponent, color.blueComponent]
        return parts.map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
    }

    /// 이 색 위에 얹을 글자색.
    var readableForeground: Color {
        guard let color = usingColorSpace(.sRGB) else { return .white }
        func linear(_ part: CGFloat) -> CGFloat {
            part <= 0.03928 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        let luminance =
            0.2126 * linear(color.redComponent) + 0.7152 * linear(color.greenComponent)
            + 0.0722 * linear(color.blueComponent)
        return luminance > 0.36 ? Color.black.opacity(0.85) : .white
    }
}

/// 디자인의 둥근 묶음 상자.
struct GroupPanel<Content: View>: View {
    var radius: CGFloat = 14
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider().overlay(Color.hairline) }
                    row
                }
            }
        }
        .padding(.horizontal, 14)
        .background(Color.group, in: .rect(cornerRadius: radius))
        .overlay {
            RoundedRectangle(cornerRadius: radius).strokeBorder(Color.hairline)
        }
    }
}

struct PanelRow<Content: View>: View {
    let label: String
    var icon: String?
    var height: CGFloat = 40
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) {
            if let icon {
                Image(systemName: icon).foregroundStyle(.secondary).frame(width: 18)
                    .accessibilityHidden(true)
            }
            Text(label).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            content
        }
        .frame(minHeight: height)
    }
}
