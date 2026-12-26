import AppKit
import SwiftUI

typealias PlatformColor = NSColor

extension NSColor {
    static var accent: NSColor { .controlAccentColor }

    nonisolated convenience init(red: CGFloat, green: CGFloat, blue: CGFloat) {
        self.init(srgbRed: red, green: green, blue: blue, alpha: 1)
    }

    var components: (red: CGFloat, green: CGFloat, blue: CGFloat)? {
        usingColorSpace(.sRGB).map { ($0.redComponent, $0.greenComponent, $0.blueComponent) }
    }
}

extension Color {
    static let settingsPanel = Color.primary.opacity(0.035)

    init(platform color: NSColor) { self.init(nsColor: color) }

    init(
        light: String, dark: String, opacity: (light: CGFloat, dark: CGFloat) = (1, 1)
    ) {
        self.init(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return NSColor(hex: isDark ? dark : light)
                    .withAlphaComponent(isDark ? opacity.dark : opacity.light)
            })
    }
}

enum Device {
    /// 화면 글에 나오는 기기 이름.
    static let name = "Mac"
    static let mainScreen = "메인 창"
    static let settingsApp = "시스템 설정"
    /// 백업 파일 이름에 넣어 기기를 구분하는 이름.
    static var uniqueName: String { Host.current().localizedName ?? name }

    // 잠자는 동안에는 날짜 변경 알림이 오지 않을 수 있다.
    static var wakes: NotificationCenter.Notifications {
        NSWorkspace.shared.notificationCenter.notifications(
            named: NSWorkspace.didWakeNotification)
    }

    static let didBecomeActive = NSApplication.didBecomeActiveNotification

    static func open(_ url: URL) async -> Bool { NSWorkspace.shared.open(url) }

    static var notificationSettings: URL? {
        let id = Bundle.main.bundleIdentifier ?? ""
        return URL(
            string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)")
    }
}

extension LogoLibrary {
    static func hasSymbol(_ name: String) -> Bool {
        NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil
    }

    /// 로고에 맞춰 선을 굵게 그린다.
    static func symbol(_ name: String) -> CGImage? {
        let configuration = NSImage.SymbolConfiguration(
            pointSize: CGFloat(glyphSide), weight: .bold)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)?
            .cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}

extension AppAlert {
    // 설정 창이나 시트에서도, 메인 창이 닫혀 있어도 보여야 해서 창에 붙이지 않는다.
    func show() {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }
}

extension LocalSettings {
    func applyActivationPolicy() {
        NSApp.setActivationPolicy(menuBarOnly ? .accessory : .regular)
        // 정책을 바꾸면 열려 있던 설정 창이 뒤로 숨는다.
        NSApp.activate()
    }
}

extension View {
    func compactMenu() -> some View { labelsHidden().pickerStyle(.menu).fixedSize() }
    func checkToggle() -> some View { toggleStyle(.checkbox) }
    func settingsRows() -> some View { self }
    func pageActions(@ViewBuilder _ actions: () -> some View) -> some View {
        toolbar { ToolbarItemGroup(placement: .primaryAction, content: actions) }
    }
    func amountKeyboard() -> some View { self }
    func addressKeyboard() -> some View { self }
    func iconEditorSheet() -> some View { frame(width: 380).glassSheet() }
    /// macOS의 시트는 따로 뜨는 창이라 SwiftUI 재질로는 뒤의 달력이 비치지 않는다.
    func glassSheet() -> some View { presentationBackground { WindowBlur().ignoresSafeArea() } }
}

private struct WindowBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
