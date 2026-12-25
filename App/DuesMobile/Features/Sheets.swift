import DuesData
import SwiftUI

extension View {
    /// 시트 하나를 띄워 두고 내용만 바꾼다. 화면마다 따로 띄우면 넘어갈 때 닫혔다가 다시 열린다.
    func sheets(_ sheet: Binding<Sheet?>) -> some View { modifier(SheetHost(sheet: sheet)) }
}

private struct SheetHost: ViewModifier {
    @Binding var sheet: Sheet?

    private struct Current: Identifiable {
        let id = 0
        let sheet: Sheet
    }

    func body(content: Content) -> some View {
        let current = Binding(
            get: { sheet.map(Current.init) }, set: { if $0 == nil { sheet = nil } })
        content.sheet(item: current) { SheetContent(current: $0.sheet, sheet: $sheet) }
    }
}

struct SheetContent: View {
    @Environment(AppModel.self) private var model
    @Environment(\.isWide) private var isWide
    let current: Sheet
    @Binding var sheet: Sheet?

    var body: some View {
        if isWide {
            let size = current.size
            sized
                .frame(
                    minWidth: 0, idealWidth: size.width, maxWidth: .infinity,
                    minHeight: 0, idealHeight: size.height, maxHeight: .infinity
                )
                .presentationSizing(.fitted)
        } else {
            sized
                .presentationDetents(detents)
                .presentationDragIndicator(.visible)
        }
    }

    private var sized: some View {
        content
            .font(.panel)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .presentationBackground(Color.sheet)
            .interactiveDismissDisabled(current.holdsInput)
    }

    @ViewBuilder private var content: some View {
        switch current {
        case .day(let day): DaySheet(day: day, sheet: $sheet)
        case .list: ListSheet(sheet: $sheet)
        case .stats: StatsSheet()
        case .settings: SettingsView(sheet: $sheet)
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
            ProgressView("파일을 읽는 중…").frame(maxHeight: .infinity)
        case .importReview(let review):
            ImportReviewView(review: review, sheet: $sheet)
        }
    }

    private var detents: Set<PresentationDetent> {
        switch current {
        case .day(let day):
            [.height(DaySheet.height(for: model.calculator.charges(in: day...day).count))]
        case .detail: [.height(664), .large]
        case .stats: [.height(580)]
        case .priceHistory: [.height(500), .large]
        case .importReview: [.height(590), .large]
        case .importing: [.height(200)]
        case .list, .settings, .presets, .add, .edit: [.large]
        }
    }
}

extension Sheet {
    /// 쓰던 내용이 있어서 쓸어내려 닫으면 안 되는 화면.
    fileprivate var holdsInput: Bool {
        switch self {
        case .add, .edit, .importing, .importReview: true
        default: false
        }
    }

    /// 아이패드에서 뜨는 창의 크기.
    fileprivate var size: CGSize {
        switch self {
        case .settings: CGSize(width: 820, height: 600)
        case .presets: CGSize(width: 660, height: 730)
        case .importing: CGSize(width: 320, height: 200)
        case .priceHistory: CGSize(width: 540, height: 560)
        case .edit, .add: CGSize(width: 540, height: 730)
        case .detail, .day, .list, .stats, .importReview: CGSize(width: 540, height: 664)
        }
    }
}
