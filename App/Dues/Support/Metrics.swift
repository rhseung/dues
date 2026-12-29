import DuesFeatures
import SwiftUI

// 두 앱이 함께 쓰는 화면의 크기. 여기는 마우스에 맞춘 값이고, 손가락에 맞춘 값은 App/DuesMobile에 있다.

enum Metrics {
    static let barButton: CGFloat = 28
    static let rowHeight: CGFloat = 40
    static let panelRadius: CGFloat = 14
    static let detailRadius: CGFloat = 18
    static let sheetRadius: CGFloat = 26
    static let rowIcon: CGFloat = 18
    static let swatch: CGFloat = 26
    static let swatchSpacing: CGFloat = 6
    static let iconPreview: CGFloat = 76
    static let iconCell: CGFloat = 36
    static let colorDot: CGFloat = 25
    static let chipHeight: CGFloat = 26
    static let chipPadding: CGFloat = 7
    static let chipSpacing: CGFloat = 4
    static let capsuleHeight: CGFloat = 24
    static let capsulePadding: CGFloat = 10
    static let monthStep: CGFloat = 24
    static let monthPillHeight: CGFloat = 28
    static let tallRow: CGFloat = 50
    static let chargeIcon: CGFloat = 30
    static let detailIcon: CGFloat = 64
    static let editorIcon: CGFloat = 64
    static let customRow: CGFloat = 40
    static let presetTile: CGFloat = 83
    static let presetIcon: CGFloat = 34
    static let tileSpacing: CGFloat = 8
    static let candidateRow: CGFloat = 50
    static let candidateIcon: CGFloat = 30
    static let tableRow: CGFloat = 44
    static let tableIcon: CGFloat = 26
    static let tableRadius: CGFloat = 12
    static let tableSpacing: CGFloat = 4
    static let tablePadding: CGFloat = 20
    /// 한 줄에 다 들어가지 않는 입력 칸을 다음 줄로 나눌지.
    static let splitsWideRows = false
    static let menuInset: CGFloat = 0
    static let radarInset: CGFloat = 33
    static let donutWidth: CGFloat = 22
    static let statHeight: CGFloat = 74
}

extension SubscriptionColumn {
    /// 이름 열은 남는 너비를 모두 쓴다.
    var width: CGFloat? {
        switch self {
        case .name: nil
        case .amount: 90
        case .cycle: 92
        case .next: 122
        case .category: 104
        case .phase: 70
        }
    }
}

extension Font {
    static let barTitle = Font.system(size: 14, weight: .bold)
    static let barButton = Font.system(size: 13, weight: .semibold)
    static let panel = Font.system(size: 13)
    static let panelNote = Font.system(size: 12)
    static let panelCaption = Font.system(size: 11)
    static let rowCaption = Font.system(size: 11.5)
    static let chip = Font.system(size: 11.5, weight: .semibold)
    static let capsule = Font.system(size: 12, weight: .semibold)
    static let monthTitle = Font.system(size: 16, weight: .medium)
    static let monthTotal = Font.system(size: 35, weight: .bold, design: .rounded)
    static let detailTitle = Font.system(size: 24, weight: .heavy)
    static let chartLabel = Font.system(size: 10.5)
    static let chartTitle = Font.system(size: 15, weight: .bold)
    static let chartAmount = Font.system(size: 24, weight: .bold, design: .rounded)
    static let statAmount = Font.system(size: 22, weight: .bold, design: .rounded)
    static let chartDate = Font.system(size: 11, design: .rounded)
    static let priceTotal = Font.system(size: 22, weight: .bold, design: .rounded)
    static let tableHeader = Font.system(size: 10.5, weight: .semibold)
    static let tableBadge = Font.system(size: 11, weight: .semibold)
}
