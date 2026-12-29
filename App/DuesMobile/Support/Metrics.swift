import DuesFeatures
import SwiftUI

// 두 앱이 함께 쓰는 화면의 크기. 여기는 손가락에 맞춘 값이고, 마우스에 맞춘 값은 App/Dues에 있다.

enum Metrics {
    static let barButton: CGFloat = 44
    static let rowHeight: CGFloat = 50
    static let panelRadius: CGFloat = 22
    static let detailRadius: CGFloat = 22
    static let rowIcon: CGFloat = 24
    static let swatch: CGFloat = 48
    static let swatchSpacing: CGFloat = 8
    static let iconPreview: CGFloat = 96
    static let iconCell: CGFloat = 46
    static let colorDot: CGFloat = 30
    static let chipHeight: CGFloat = 34
    static let chipPadding: CGFloat = 13
    static let chipSpacing: CGFloat = 7
    static let capsuleHeight: CGFloat = 34
    static let capsulePadding: CGFloat = 14
    static let monthStep: CGFloat = 44
    static let monthPillHeight: CGFloat = 32
    static let tallRow: CGFloat = 62
    static let chargeIcon: CGFloat = 36
    static let detailIcon: CGFloat = 84
    static let editorIcon: CGFloat = 88
    static let customRow: CGFloat = 54
    static let presetTile: CGFloat = 98
    static let presetIcon: CGFloat = 42
    static let tileSpacing: CGFloat = 9
    static let candidateRow: CGFloat = 65
    static let candidateIcon: CGFloat = 36
    static let tableRow: CGFloat = 57
    static let tableIcon: CGFloat = 32
    static let tableRadius: CGFloat = 16
    static let tableSpacing: CGFloat = 6
    static let tablePadding: CGFloat = 40
    /// 한 줄에 다 들어가지 않는 입력 칸을 다음 줄로 나눌지.
    static let splitsWideRows = true
    /// 메뉴 버튼이 오른쪽에 품은 여백. Form 밖에서는 빼야 다른 줄의 값과 끝이 맞는다.
    static let menuInset: CGFloat = 12
    static let radarInset: CGFloat = 32
    static let donutWidth: CGFloat = 26
    static let statHeight: CGFloat = 92
}

extension SubscriptionColumn {
    /// 이름 열은 남는 너비를 모두 쓴다.
    var width: CGFloat? {
        switch self {
        case .name: nil
        case .amount: 104
        case .cycle: 104
        case .next: 146
        case .category: 124
        case .phase: 82
        }
    }
}

extension Font {
    static let barTitle = Font.body.weight(.bold)
    static let barButton = Font.callout.weight(.semibold)
    static let panel = Font.callout
    static let panelNote = Font.footnote
    static let panelCaption = Font.footnote
    static let rowCaption = Font.footnote
    static let chip = Font.system(.subheadline, weight: .semibold)
    static let capsule = Font.system(.subheadline, weight: .semibold)
    static let monthTitle = Font.system(.body, weight: .medium)
    static let monthTotal = Font.system(size: 46, weight: .bold, design: .rounded)
    static let detailTitle = Font.system(.title, weight: .heavy)
    static let chartLabel = Font.system(size: 12)
    static let chartTitle = Font.system(.headline, weight: .bold)
    static let chartAmount = Font.system(.title, design: .rounded, weight: .bold)
    static let statAmount = Font.system(.title, design: .rounded, weight: .bold)
    static let chartDate = Font.system(.caption2, design: .rounded)
    static let priceTotal = Font.system(.title, design: .rounded, weight: .bold)
    static let tableHeader = Font.system(.footnote, weight: .semibold)
    static let tableBadge = Font.system(.caption, weight: .semibold)
}
