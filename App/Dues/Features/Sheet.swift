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
    #if DEBUG
        case logos
    #endif

    var id: Self { self }
}

struct SheetContent: View {
    @Environment(AppModel.self) private var model
    let current: Sheet
    @Binding var sheet: Sheet?

    var body: some View {
        content
            .environment(model)
            .background(Color.sheet)
    }

    @ViewBuilder private var content: some View {
        switch current {
        case .presets(let startDay):
            PresetPicker(startDay: startDay ?? model.today, sheet: $sheet)
        case .add(let seed):
            SubscriptionEditor(draft: seed.draft(in: model), editing: nil, sheet: $sheet)
        case .edit(let id):
            found(id) { subscription in
                SubscriptionEditor(
                    draft: SubscriptionDraft(subscription, on: model.today), editing: id,
                    sheet: $sheet)
            }
        case .detail(let id):
            found(id) { DetailView(subscription: $0, sheet: $sheet) }
        case .priceHistory(let id):
            found(id) { PriceHistoryView(subscription: $0, sheet: $sheet) }
        case .importing:
            // 이미지 인식은 처음 쓸 때 몇 초 걸린다.
            ProgressView("파일을 읽는 중…").frame(width: 260, height: 140)
        case .importReview(let review):
            ImportReviewView(review: review, sheet: $sheet)
        #if DEBUG
            case .logos: LogoSheet()
        #endif
        }
    }

    // 열어 둔 사이에 CLI나 다른 Mac이 구독을 지울 수 있다.
    @ViewBuilder
    private func found(
        _ id: UUID, @ViewBuilder _ content: (Subscription) -> some View
    ) -> some View {
        if let subscription = model.library.subscription(id) {
            content(subscription)
        } else {
            ContentUnavailableView {
                Label("지워진 구독이에요", systemImage: "questionmark.circle")
            } actions: {
                Button("닫기") { sheet = nil }.keyboardShortcut(.cancelAction)
            }
            .frame(width: 360, height: 240)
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
