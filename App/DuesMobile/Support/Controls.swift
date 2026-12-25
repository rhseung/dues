import SwiftUI

enum SheetBarMetrics {
    static let content: CGFloat = 44
    static let top: CGFloat = 16
    static let bottom: CGFloat = 12
    static let height = content + top + bottom
}

/// 시트 맨 위의 제목과 양쪽 버튼.
struct SheetBar<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String?
    var isWarning = false
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(title).font(.body.weight(.bold)).accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.footnote)
                        .foregroundStyle(isWarning ? Color.increase : .secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 74)
            HStack {
                leading
                Spacer()
                trailing
            }
        }
        .frame(minHeight: SheetBarMetrics.content)
        .padding(.horizontal, 16)
        .padding(.top, SheetBarMetrics.top)
        .padding(.bottom, SheetBarMetrics.bottom)
    }
}

struct CircleButton: View {
    let label: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(label, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(CircleButtonStyle())
    }

    static func close(_ action: @escaping () -> Void) -> some View {
        CircleButton(label: "닫기", symbol: "xmark", action: action)
            .keyboardShortcut(.cancelAction)
    }
}

struct CircleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(width: 44, height: 44)
            .background(Color.control, in: .circle)
            .contentShape(.circle)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PillButtonStyle: ButtonStyle {
    var isProminent = false
    var height: CGFloat = 44
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .foregroundStyle(isProminent ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .padding(.horizontal, 17)
            .frame(height: height)
            .background(isProminent ? Color.accentColor : .control, in: .capsule)
            .contentShape(.capsule)
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.6 : 1)
    }
}

struct SearchField: View {
    let prompt: String
    @Binding var text: String
    var height: CGFloat = 50

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(prompt, text: $text)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !text.isEmpty {
                Button("지우기", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .padding(.horizontal, height * 0.34)
        .frame(height: height)
        .panelBackground(radius: height / 2)
    }
}
