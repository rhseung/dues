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

/// 열어 둔 사이에 CLI나 다른 기기가 구독을 지울 수 있다.
struct ExistingSubscription<Content: View>: View {
    @Environment(AppModel.self) private var model
    let id: UUID
    @Binding var sheet: Sheet?
    @ViewBuilder let content: (Subscription) -> Content

    var body: some View {
        if let subscription = model.library.subscription(id) {
            content(subscription)
        } else {
            ContentUnavailableView {
                Label("지워진 구독이에요", systemImage: "questionmark.circle")
            } actions: {
                Button("닫기") { sheet = nil }.keyboardShortcut(.cancelAction)
            }
            .frame(minWidth: 320, minHeight: 240)
        }
    }
}
