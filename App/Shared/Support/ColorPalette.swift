import SwiftUI

struct ColorPalette: View {
    @Binding var hex: String
    @State private var typed: String?

    private static let colors = [
        ("빨강", "E5484D"), ("주황", "FF9F0A"), ("노랑", "FFC800"), ("초록", "30A46C"),
        ("청록", "12A5B8"), ("파랑", "0A84FF"), ("보라", "7C6CF6"), ("자주", "BF5AF2"),
        ("분홍", "EC5E9C"), ("갈색", "A0785A"), ("검정", "1C1C1E"), ("회색", "8E8E93"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Metrics.swatchColumns, spacing: Metrics.swatchSpacing) {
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
                TextField("색 코드", text: Binding(get: { typed ?? hex }, set: type))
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

struct ColorChip: View {
    let name: String
    let hex: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle().fill(Color(hex: hex))
                .overlay { Circle().strokeBorder(.primary.opacity(0.18)) }
                .padding(isSelected ? 4 : 1)
                .overlay {
                    if isSelected { Circle().strokeBorder(Color(hex: hex), lineWidth: 2) }
                }
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: Metrics.swatch)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ColorSwatch: View {
    let label: String
    @Binding var hex: String
    @State private var isOpen = false

    var body: some View {
        Button {
            isOpen = true
        } label: {
            Circle().fill(Color(hex: hex))
                .overlay { Circle().strokeBorder(.primary.opacity(0.18)) }
                .frame(width: 18, height: 18)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            ColorPalette(hex: $hex).padding(Spacing.edge)
                .presentationCompactAdaptation(.popover)
        }
    }
}
