import SwiftUI

enum SheetBarMetrics {
    static let bottom: CGFloat = 12
    static let height = Metrics.barButton + Spacing.edge + bottom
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
                Text(title).font(.barTitle).accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(.panelNote)
                        .foregroundStyle(isWarning ? Color.increase : .secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Metrics.barButton * 1.7)
            HStack {
                leading
                Spacer()
                trailing
            }
        }
        .frame(minHeight: Metrics.barButton)
        .padding(.horizontal, Spacing.edge)
        .padding(.top, Spacing.edge)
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
            .font(.system(size: Metrics.barButton * 0.37, weight: .semibold))
            .frame(width: Metrics.barButton, height: Metrics.barButton)
            .glassEffect(.regular.interactive(), in: .circle)
            .contentShape(.circle)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PillButtonStyle: ButtonStyle {
    var isProminent = false
    var height = Metrics.barButton
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.barButton)
            .foregroundStyle(isProminent ? AnyShapeStyle(Color.window) : AnyShapeStyle(.primary))
            .padding(.horizontal, height * 0.38)
            .frame(height: height)
            .background(isProminent ? Color.primary : .clear, in: .capsule)
            .glassEffect(isProminent ? .identity : .regular.interactive(), in: .capsule)
            .contentShape(.capsule)
            .opacity(!isEnabled ? 0.4 : configuration.isPressed ? 0.6 : 1)
    }
}
