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
    static let mainScreen = LocalizedStringResource.deviceMainWindow
    static let settingsApp = LocalizedStringResource.deviceSystemSettings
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
    func glassSheet() -> some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.sheetRadius)
        // 창이 투명해지면 모서리를 잘라 주던 바탕도 없어져, 번진 색이 유리 밖으로 나간다.
        return clipShape(shape)
            .background { SheetWindow() }
            .presentationBackground { Color.clear.glassEffect(.regular, in: shape) }
    }
}

/// 시트가 뜨는 창을 투명하게 하고 부모 창의 가운데에 둔다.
private struct SheetWindow: NSViewRepresentable {
    final class Adjuster: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            // 창에 들어온 지금은 아직 시트로 붙기 전이고, 화면에 뜬 뒤에 고치면 깜빡인다.
            for name in [NSWindow.willBeginSheetNotification, NSWindow.didResizeNotification] {
                NotificationCenter.default.addObserver(
                    self, selector: #selector(adjust), name: name, object: nil)
            }
        }

        @objc private func adjust() {
            guard let window, let parent = window.sheetParent else { return }
            // 시스템이 까는 불투명한 바탕이 남으면 유리에 뒤의 달력이 비치지 않는다.
            window.isOpaque = false
            window.backgroundColor = .clear
            let views = window.contentView?.superview?.subviews ?? []
            for case let backing as NSVisualEffectView in views { backing.isHidden = true }
            SheetCentering.install(on: parent)
        }
    }

    func makeNSView(context: Context) -> Adjuster { Adjuster() }
    func updateNSView(_ view: Adjuster, context: Context) {}
}

/// 시스템은 시트를 도구 막대 아래에 붙여서, 창보다 긴 시트가 아래로 치우친다. 붙은 시트는 창을 직접 옮겨도
/// 되돌아가서 위치를 정하는 대리자로 답해야 한다. 나머지 물음은 SwiftUI의 대리자에게 그대로 넘긴다.
private final class SheetCentering: NSObject, NSWindowDelegate {
    private static var key: UInt8 = 0
    // AppKit은 대리자를 메인 스레드에서만 부른다.
    nonisolated(unsafe) private weak var original: NSWindowDelegate?

    static func install(on window: NSWindow) {
        guard !(window.delegate is SheetCentering) else { return }
        let centering = SheetCentering()
        centering.original = window.delegate
        // 창은 대리자를 붙잡아 두지 않는다.
        objc_setAssociatedObject(window, &key, centering, .OBJC_ASSOCIATION_RETAIN)
        window.delegate = centering
    }

    func window(_ window: NSWindow, willPositionSheet sheet: NSWindow, using rect: NSRect) -> NSRect
    {
        var top = (window.frame.height + sheet.frame.height) / 2
        if let screen = window.screen?.visibleFrame {
            let bottom = screen.minY - window.frame.minY + sheet.frame.height
            top = min(max(top, bottom), screen.maxY - window.frame.minY)
        }
        return NSRect(x: rect.minX, y: top, width: rect.width, height: rect.height)
    }

    nonisolated override func responds(to selector: Selector?) -> Bool {
        super.responds(to: selector) || original?.responds(to: selector) == true
    }

    nonisolated override func forwardingTarget(for selector: Selector?) -> Any? { original }
}
