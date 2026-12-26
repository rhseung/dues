import DuesFeatures
import SwiftUI

struct SheetContent: View {
    @Environment(AppModel.self) private var model
    let current: Sheet
    @Binding var sheet: Sheet?

    var body: some View {
        content
            .environment(model)
            .glassSheet()
    }

    @ViewBuilder private var content: some View {
        switch current {
        case .presets(let startDay):
            PresetPicker(startDay: startDay ?? model.today, sheet: $sheet)
        case .add(let seed):
            SubscriptionEditor(.init(adding: seed, in: model.workspace), sheet: $sheet)
        case .edit(let id):
            ExistingSubscription(id: id, sheet: $sheet) {
                SubscriptionEditor(.init(editing: $0, in: model.workspace), sheet: $sheet)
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
            ImportReviewView(
                title: review.title, review: .init(review.result, in: model.workspace),
                sheet: $sheet)
        #if DEBUG
            case .logos: LogoSheet()
        #endif
        }
    }
}
