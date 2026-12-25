import DuesData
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
        case stats
        case settings
    #elseif DEBUG
        case logos
    #endif

    var id: Self { self }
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

struct EditorSeed: Hashable {
    var preset: ServicePreset?
    var name = ""
    var startDay: CalendarDay

    func draft(in model: AppModel) -> SubscriptionDraft {
        var draft = SubscriptionDraft(
            name: preset?.name ?? name, price: .zero(model.library.preferences.baseCurrency),
            cycle: preset?.billsYearly == true ? .yearly : .monthly, startDay: startDay)
        draft.listID = model.listFilter ?? model.library.lists.first?.id
        if let preset {
            draft.icon = preset.icon
            draft.categoryID =
                model.library.categories.first { $0.name == preset.categoryName }?.id
        }
        return draft
    }
}
