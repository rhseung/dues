import DuesCore
import DuesFeatures
import SwiftUI

enum Sheet: Identifiable, Hashable {
    case presets(startDay: CalendarDay?)
    case add(EditorSeed)
    case edit(UUID)
    case detail(UUID)
    case priceHistory(UUID)
    case importing
    case importReview(ImportReview)
    #if os(iOS)
        // Mac에서는 창의 화면이거나 따로 열리는 창이다.
        case day(CalendarDay)
        case list
        case settings
    #elseif DEBUG
        case logos
    #endif

    var id: Self { self }

    /// 닫으면 적고 있던 내용이 사라진다.
    var isEditing: Bool {
        switch self {
        case .add, .edit, .importing, .importReview, .priceHistory: true
        default: false
        }
    }
}
