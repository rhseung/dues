import AppKit
import DuesData
import SwiftUI
import UniformTypeIdentifiers

struct IconEditor: View {
    @Binding var icon: ServiceIcon
    let name: String

    private static let symbols = [
        ("반복", "repeat"), ("AI", "sparkles"), ("음성", "waveform"), ("클라우드", "cloud.fill"),
        ("영상", "play.tv"), ("음악", "music.note"), ("헤드폰", "headphones"),
        ("메시지", "message.fill"), ("전화", "phone.fill"), ("디자인", "paintpalette.fill"),
        ("사진", "camera.fill"), ("게임", "gamecontroller.fill"), ("뉴스", "newspaper.fill"),
        ("책", "book.fill"), ("학습", "graduationcap.fill"), ("배송", "shippingbox.fill"),
        ("음식", "fork.knife"), ("쇼핑", "cart.fill"), ("카드", "creditcard.fill"),
        ("비밀번호", "key.fill"), ("보안", "lock.shield.fill"), ("할 일", "checklist"),
        ("터미널", "terminal.fill"), ("문서", "doc.fill"), ("운동", "dumbbell.fill"),
        ("건강", "heart.fill"), ("교통", "car.fill"), ("집", "house.fill"),
        ("지구본", "globe"), ("앱", "square.stack.3d.up.fill"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("사진 고르기…", action: choosePhoto)
                Spacer()
                Button("되돌리기") { icon = original }
                    .disabled(icon == original)
                    .help("서비스 로고나 이름의 첫 글자로 되돌리기")
            }
            TextField("글자나 이모지", text: letters)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(26), spacing: 6), count: 6)) {
                ForEach(Self.symbols, id: \.1) { name, symbol in button(name, symbol) }
            }
            // 사진은 원을 가득 채워서, 색은 달력 칸과 상세 화면의 바탕에만 쓰인다.
            ColorPalette(hex: Binding(get: { icon.tint }, set: { icon.colorHex = $0 }))
        }
        .frame(width: 186)
        .padding(Spacing.edge)
    }

    // 색까지 되돌린다. 사진에서 뽑은 색이 남으면 로고가 엉뚱한 바탕에 놓인다.
    private var original: ServiceIcon { ServicePreset.icon(for: name) }

    // 두 글자가 넘는 값은 SF Symbol 이름이다.
    private var letters: Binding<String> {
        Binding(
            get: { icon.symbol.flatMap { $0.count > 2 ? nil : $0 } ?? "" },
            set: { text in
                // 기호를 고르면 빈 칸이 다시 들어온다. 그때 고른 기호를 지우면 안 된다.
                if text.isEmpty, (icon.symbol?.count ?? 0) > 2 { return }
                icon.symbol = text.isEmpty ? nil : String(text.prefix(2))
                if !text.isEmpty { icon.image = nil }
            })
    }

    private func button(_ name: String, _ symbol: String) -> some View {
        let isSelected = icon.symbol == symbol && icon.image == nil
        return Button {
            icon.symbol = symbol
            icon.image = nil
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(
                    isSelected ? NSColor.controlAccentColor.readableForeground : .primary
                )
                .frame(width: 26, height: 26)
                .background(
                    isSelected ? Color.accentColor : Color.control, in: .rect(cornerRadius: 7)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func choosePhoto() {
        let panel = NSOpenPanel()
        panel.message = "아이콘으로 쓸 사진을 고르세요."
        panel.allowedContentTypes = [.image]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let photo = IconImage(contentsOf: url) else {
            AppAlert(ImportError.unreadable).show()
            return
        }
        icon = ServiceIcon(symbol: nil, colorHex: photo.colorHex, image: photo.png)
    }
}
