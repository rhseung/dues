import DuesData
import SwiftUI

struct CalendarStyle {
    let spacing: CGFloat
    let radius: CGFloat
    let weekdaySize: CGFloat
    let numberSize: CGFloat
    let numberInset: CGFloat
    /// 칸의 크기와 나란히 놓을 로고 수로 정한 로고 하나의 크기.
    let iconSize: (CGSize, Int) -> CGFloat

    /// 로고를 겹쳐 놓아도 칸을 넘지 않는 크기.
    static func fitted(_ size: CGFloat, count: Int, in width: CGFloat) -> CGFloat {
        min(size, width / (1 + 0.625 * CGFloat(max(count, 1) - 1)))
    }
}
