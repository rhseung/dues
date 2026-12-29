import DuesCore
import DuesData
import SwiftUI

/// 완료를 눌러야 고른 아이콘이 구독에 들어간다.
struct IconEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var icon: ServiceIcon
    let name: String
    @State private var draft: ServiceIcon

    private static let columns = 7

    private static let colors: [(LocalizedStringResource, String)] = [
        (.colorRed, "FF5E57"), (.colorOrange, "F08A3C"), (.colorYellow, "EFBB2E"),
        (.colorGreen, "3FB66B"),
        (.colorTeal, "2FB3C6"), (.colorBlue, "4C7DFF"), (.colorGray, "8E8E93"),
    ]

    private static let symbols: [(LocalizedStringResource, String)] = [
        (.glyphVideo, "movieclapper.fill"), (.glyphMusic, "music.note"),
        (.glyphHeadphones, "headphones"),
        (.glyphGames, "gamecontroller.fill"), (.glyphBooks, "book.fill"),
        (.glyphNews, "newspaper.fill"),
        (.glyphDesign, "paintpalette.fill"),
        (.glyphAi, "sparkles"), (.glyphCloud, "cloud.fill"), (.glyphStorage, "externaldrive.fill"),
        (.glyphSecurity, "lock.fill"), (.glyphPhotos, "camera.fill"),
        (.glyphWork, "briefcase.fill"),
        (.glyphInvesting, "chart.line.uptrend.xyaxis"),
        (.glyphShopping, "cart.fill"), (.glyphFood, "fork.knife"), (.glyphFitness, "dumbbell.fill"),
        (.glyphStar, "star.fill"), (.glyphMoon, "moon.fill"), (.glyphFlame, "flame.fill"),
        (.glyphCamping, "tent.fill"),
    ]

    init(icon: Binding<ServiceIcon>, name: String) {
        _icon = icon
        self.name = name
        _draft = State(initialValue: icon.wrappedValue)
    }

    var body: some View {
        VStack(spacing: 0) {
            bar
            VStack(spacing: Spacing.between) {
                ServiceIconView(
                    icon: draft, name: name.isEmpty ? "?" : name, size: Metrics.iconPreview)
                palette.padding(.vertical, Metrics.colorDot * 0.3)
                symbols
                letters
                photo
            }
            .padding(.horizontal, Spacing.edge)
            .padding(.bottom, Spacing.edge)
        }
        .font(.panel)
        .background(alignment: .top) {
            Glow(color: Color(hex: draft.accentHex(for: name) ?? draft.tint))
        }
    }

    private var bar: some View {
        SheetBar(title: Text(.iconTitle)) {
            CircleButton(label: .commonBack, symbol: "chevron.left") { dismiss() }
                .keyboardShortcut(.cancelAction)
        } trailing: {
            HStack(spacing: 8) {
                if draft != original {
                    CircleButton(label: .iconRestore, symbol: "arrow.uturn.backward") {
                        draft = original
                    }
                    .help(.iconRestoreHelp)
                }
                Button(.commonDone) {
                    icon = draft
                    dismiss()
                }
                .buttonStyle(PillButtonStyle(isProminent: true))
                .keyboardShortcut(.defaultAction)
            }
        }
    }

    // 색까지 되돌린다. 사진에서 뽑은 색이 남으면 로고가 엉뚱한 바탕에 놓인다.
    private var original: ServiceIcon { ServicePreset.icon(for: name) }

    private var palette: some View {
        HStack(spacing: Metrics.colorDot * 0.5) {
            ForEach(Self.colors, id: \.1) { name, hex in
                let isSelected = draft.tint.uppercased() == hex
                Button {
                    draft.colorHex = hex
                } label: {
                    Circle().fill(Color(hex: hex))
                        .frame(width: Metrics.colorDot, height: Metrics.colorDot)
                        .overlay {
                            if isSelected {
                                Circle().inset(by: -4).strokeBorder(.primary, lineWidth: 2)
                            }
                        }
                        .contentShape(Circle().inset(by: -Metrics.colorDot * 0.25))
                }
                .buttonStyle(.plain)
                .help(name)
                .accessibilityLabel(name)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var symbols: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: Self.columns),
            spacing: 4
        ) {
            ForEach(Self.symbols, id: \.1) { name, symbol in button(name, symbol) }
        }
        .padding(8)
        .panelBackground()
    }

    private func button(_ name: LocalizedStringResource, _ symbol: String) -> some View {
        let isSelected = draft.symbol == symbol && draft.image == nil
        return Button {
            draft.symbol = symbol
            draft.image = nil
        } label: {
            Image(systemName: symbol)
                .font(.system(size: Metrics.iconCell * 0.42, weight: .medium))
                .frame(maxWidth: .infinity)
                .frame(height: Metrics.iconCell)
                .background(
                    isSelected ? Color.primary.opacity(0.18) : .clear,
                    in: .rect(cornerRadius: Metrics.iconCell * 0.3)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var letters: some View {
        GroupPanel {
            HStack(spacing: 8) {
                rowIcon("keyboard")
                TextField(.iconLetters, text: letterText).textFieldStyle(.plain)
            }
            .panelRow()
        }
    }

    // 두 글자가 넘는 값은 SF Symbol 이름이다.
    private var letterText: Binding<String> {
        Binding(
            get: { draft.symbol.flatMap { $0.count > 2 ? nil : $0 } ?? "" },
            set: { text in
                // 기호를 고르면 빈 칸이 다시 들어온다. 그때 고른 기호를 지우면 안 된다.
                if text.isEmpty, (draft.symbol?.count ?? 0) > 2 { return }
                draft.symbol = text.isEmpty ? nil : String(text.prefix(2))
                if !text.isEmpty { draft.image = nil }
            })
    }

    private var photo: some View {
        GroupPanel {
            PhotoButton { photo in
                draft = ServiceIcon(symbol: nil, colorHex: photo.colorHex, image: photo.png)
            } label: {
                HStack(spacing: 8) {
                    rowIcon("photo")
                    Text(.iconChoosePhoto)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .panelRow()
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func rowIcon(_ symbol: String) -> some View {
        Image(systemName: symbol).foregroundStyle(.secondary).frame(width: Metrics.rowIcon)
            .accessibilityHidden(true)
    }
}
