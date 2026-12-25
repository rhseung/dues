import SwiftUI

enum MainWindow {
    static let baseHeight: CGFloat = 426
    static let growth = CGSize(width: 240, height: 160)
}

extension Navigation.Mode {
    var baseWidth: CGFloat { self == .table ? 760 : 616 }
}

/// 표는 캘린더보다 넓어야 해서, 화면을 오갈 때 창이 표 너비로 남지 않게 늘린 만큼만 유지한다.
struct MainWindowWidth: NSViewRepresentable {
    let base: CGFloat
    let settings: LocalSettings

    func makeNSView(context: Context) -> Sizer { Sizer(base: base, settings: settings) }
    func updateNSView(_ view: Sizer, context: Context) { view.base = base }

    final class Sizer: NSView {
        var base: CGFloat { didSet { if base != oldValue { apply() } } }
        private let settings: LocalSettings

        init(base: CGFloat, settings: LocalSettings) {
            self.base = base
            self.settings = settings
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        override func viewDidEndLiveResize() {
            super.viewDidEndLiveResize()
            guard let window else { return }
            settings.extraWidth = min(max(0, window.frame.width - base), MainWindow.growth.width)
        }

        private func apply() {
            // SwiftUI가 새 화면의 최소, 최대 크기를 창에 넣기 전에 바꾸면 이전 한도로 되돌아간다.
            DispatchQueue.main.async { [self] in
                guard let window else { return }
                var frame = window.frame
                frame.size.width = base + settings.extraWidth
                if let screen = window.screen?.visibleFrame {
                    frame.origin.x = max(
                        screen.minX, min(frame.minX, screen.maxX - frame.width))
                }
                window.setFrame(frame, display: true)
            }
        }
    }
}
