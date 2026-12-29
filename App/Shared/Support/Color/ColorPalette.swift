import SwiftUI

struct ColorPalette: View {
    @Binding var hex: String
    @State private var typed: String?

    private static let colors: [(LocalizedStringResource, String)] = [
        (.colorRed, "E5484D"), (.colorOrange, "FF9F0A"), (.colorYellow, "FFC800"),
        (.colorGreen, "30A46C"),
        (.colorTeal, "12A5B8"), (.colorBlue, "0A84FF"), (.colorPurple, "7C6CF6"),
        (.colorMagenta, "BF5AF2"),
        (.colorPink, "EC5E9C"), (.colorBrown, "A0785A"), (.colorBlack, "1C1C1E"),
        (.colorGray, "8E8E93"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Metrics.swatchColumns, spacing: 8) {
                ForEach(Self.colors, id: \.1) { name, value in
                    ColorChip(name: name, hex: value, isSelected: hex.uppercased() == value) {
                        typed = nil
                        hex = value
                    }
                }
            }
            HStack(spacing: 8) {
                Circle().fill(Color(hex: hex)).frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                Text("#").foregroundStyle(.secondary)
                TextField(.colorCode, text: Binding(get: { typed ?? hex }, set: type))
                    .textFieldStyle(.plain)
                    .font(.panelNote.monospaced())
                    .onSubmit { typed = nil }
            }
            .padding(.horizontal, Metrics.capsulePadding)
            .frame(height: Metrics.capsuleHeight + 4)
            .background(Color.control, in: .capsule)
        }
        .frame(width: Metrics.swatchGridWidth)
    }

    // 여섯 자리가 다 차기 전에는 색을 바꾸지 않는다. 덜 쓴 값은 다른 색으로 읽힌다.
    private func type(_ text: String) {
        let digits = String(text.uppercased().filter(\.isHexDigit).prefix(6))
        typed = digits
        if digits.count == 6 { hex = digits }
    }
}
