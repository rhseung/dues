import DuesData
import SwiftUI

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
            ExistingSubscription(id: id, sheet: $sheet) { subscription in
                SubscriptionEditor(
                    draft: SubscriptionDraft(subscription, on: model.today), editing: id,
                    sheet: $sheet)
            }
        case .detail(let id):
            ExistingSubscription(id: id, sheet: $sheet) {
                DetailView(subscription: $0, sheet: $sheet)
            }
        case .priceHistory(let id):
            ExistingSubscription(id: id, sheet: $sheet) {
                PriceHistoryView(subscription: $0, sheet: $sheet)
            }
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
}
