import SwiftUI
import UIKit

typealias PlatformColor = UIColor

extension UIColor {
    static var accent: UIColor { .systemBlue }

    nonisolated convenience init(red: CGFloat, green: CGFloat, blue: CGFloat) {
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }

    var components: (red: CGFloat, green: CGFloat, blue: CGFloat)? {
        var (red, green, blue): (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        return getRed(&red, green: &green, blue: &blue, alpha: nil) ? (red, green, blue) : nil
    }
}

extension Color {
    static let settingsPanel = Color.group

    init(platform color: UIColor) { self.init(uiColor: color) }

    init(
        light: String, dark: String, opacity: (light: CGFloat, dark: CGFloat) = (1, 1)
    ) {
        // UIKit은 이 클로저를 메인 스레드 밖에서도 부른다.
        self.init(
            uiColor: UIColor { @Sendable traits in
                let isDark = traits.userInterfaceStyle == .dark
                return UIColor(hex: isDark ? dark : light)
                    .withAlphaComponent(isDark ? opacity.dark : opacity.light)
            })
    }
}

enum Device {
    /// 화면 글에 나오는 기기 이름.
    static let name = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
    static let mainScreen = LocalizedStringResource.deviceCalendar
    static let settingsApp = LocalizedStringResource.deviceSettings
    /// 백업 파일 이름에 넣어 기기를 구분하는 이름.
    static var uniqueName: String { UIDevice.current.name }

    // 뒤에 있는 동안에는 날짜 변경 알림이 오지 않는다.
    static var wakes: NotificationCenter.Notifications {
        NotificationCenter.default.notifications(
            named: UIApplication.willEnterForegroundNotification)
    }

    static let didBecomeActive = UIApplication.didBecomeActiveNotification

    // 알림을 눌러 앱이 막 뜨는 중이면 아직 다른 앱을 열 수 없다.
    static func open(_ url: URL) async -> Bool {
        if UIApplication.shared.applicationState != .active {
            for await _ in NotificationCenter.default.notifications(named: didBecomeActive)
                .map({ _ in () })
            { break }
        }
        return await UIApplication.shared.open(url)
    }

    static var notificationSettings: URL? {
        URL(string: UIApplication.openNotificationSettingsURLString)
    }
}

extension LogoLibrary {
    static func hasSymbol(_ name: String) -> Bool { UIImage(systemName: name) != nil }

    /// 로고에 맞춰 선을 굵게 그린다.
    static func symbol(_ name: String) -> CGImage? {
        let configuration = UIImage.SymbolConfiguration(
            pointSize: CGFloat(glyphSide), weight: .bold)
        guard let image = UIImage(systemName: name, withConfiguration: configuration) else {
            return nil
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: image.size, format: format)
            .image { _ in image.draw(at: .zero) }.cgImage
    }
}

extension AppAlert {
    private static var window: UIWindow?

    // 시트가 열리거나 닫히는 중에도 보여야 해서 따로 만든 창에 띄운다.
    func show() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard
            let scene = scenes.first(where: { $0.activationState == .foregroundActive })
                ?? scenes.first
        else { return }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        Self.window = window
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(
            UIAlertAction(title: String(localized: .commonOk), style: .default) { _ in
                if Self.window === window { Self.window = nil }
            })
        window.rootViewController?.present(alert, animated: true)
    }
}

extension View {
    func compactMenu() -> some View {
        labelsHidden().pickerStyle(.menu).fixedSize().tint(.primary)
    }

    func checkToggle() -> some View { toggleStyle(CheckToggleStyle()) }

    /// 묶음 상자를 시트 바탕보다 밝게 칠한다. 시스템 색은 어두운 화면에서 바탕보다 어둡다.
    func settingsRows() -> some View { listRowBackground(Color.group) }

    func pageActions(@ViewBuilder _ actions: () -> some View) -> some View {
        modifier(PageActions(actions: actions()))
    }

    func amountKeyboard() -> some View { keyboardType(.decimalPad) }

    func addressKeyboard() -> some View {
        keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
    }
}

// iPad 설정은 내비게이션 막대가 없어서 화면 안에 버튼을 놓는다.
private struct PageActions<Actions: View>: ViewModifier {
    @Environment(\.isWide) private var isWide
    let actions: Actions

    func body(content: Content) -> some View {
        if isWide {
            // `safeAreaInset`에 넣으면 스크롤한 내용이 버튼 밑으로 비친다.
            VStack(spacing: 8) {
                HStack(spacing: 8) { actions }
                    .labelStyle(.iconOnly)
                    .buttonStyle(CircleButtonStyle())
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, Spacing.edge)
                content
            }
        } else {
            content.toolbar { ToolbarItemGroup(placement: .topBarTrailing) { actions } }
        }
    }
}

private struct CheckToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 24))
                .foregroundStyle(configuration.isOn ? Color.accentColor : .secondary)
                .frame(width: 28, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel { _ in configuration.label }
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
