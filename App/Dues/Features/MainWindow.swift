import SwiftUI

enum MainWindow {
    static let baseHeight: CGFloat = 426
    static let growth = CGSize(width: 240, height: 160)
}

extension Navigation.Mode {
    var baseWidth: CGFloat { self == .table ? 760 : 616 }
}
