import DuesFeatures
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

/// 내용이 다 들어가는 시트 높이. 줄 수가 구독마다 달라서 높이를 고정하면 아래가 비거나 잘린다.
private struct SheetHeight: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

extension View {
    func measuresSheet(adding extra: CGFloat = 0) -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(key: SheetHeight.self, value: proxy.size.height + extra)
            }
        }
    }

    func iconEditorSheet() -> some View { modifier(IconEditorSheet()) }

    /// 아이패드 가운데에 뜨는 시트는 시스템이 불투명하게 칠해서, 유리를 깔아도 뒤가 비치지 않는다.
    @ViewBuilder fileprivate func glassDialog() -> some View {
        if #available(iOS 26.1, *) {
            // `presentationBackground`를 쓰면 SwiftUI가 불투명한 바탕을 다시 깐다.
            background {
                Color.clear
                    .glassEffect(
                        .regular, in: .rect(corners: .concentric(minimum: 34), isUniform: true)
                    )
                    .ignoresSafeArea()
            }
            .background { ClearSheetBackground() }
        } else {
            presentationBackground(.ultraThinMaterial)
        }
    }
}

@available(iOS 26.1, *)
private struct ClearSheetBackground: UIViewRepresentable {
    final class Clearer: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            let responders = sequence(first: self as UIResponder, next: \.next)
            let controller = responders.lazy.compactMap { $0 as? UIViewController }.first
            controller?.presentationController?.backgroundEffect = UIVisualEffect()
        }
    }

    func makeUIView(context: Context) -> Clearer { Clearer() }
    func updateUIView(_ view: Clearer, context: Context) {}
}

private struct IconEditorSheet: ViewModifier {
    @Environment(\.isWide) private var isWide
    @State private var measured: CGFloat = 0

    func body(content: Content) -> some View {
        if isWide {
            content.presentationSizing(SheetSizing(width: 480, height: nil)).glassDialog()
        } else {
            // 키보드가 올라와도 글자 칸까지 밀어 올릴 수 있어야 한다.
            ScrollView { content.measuresSheet() }
                .scrollIndicators(.never)
                .scrollBounceBehavior(.basedOnSize)
                .onPreferenceChange(SheetHeight.self) { [$measured] in $measured.wrappedValue = $0 }
                .presentationDetents([.height(measured > 0 ? measured : 580)])
                .presentationDragIndicator(.visible)
        }
    }
}

/// `.fitted`는 시트를 연 뒤 내용이 바뀌면 줄기만 하고 커지지 않아, 작은 시트에서 넘어간 화면이 잘린다.
private struct SheetSizing: PresentationSizing {
    let width: CGFloat
    let height: CGFloat?

    func proposedSize(
        for root: PresentationSizingRoot, context: PresentationSizingContext
    ) -> ProposedViewSize {
        let fitting = root.sizeThatFits(ProposedViewSize(width: width, height: nil))
        return ProposedViewSize(width: width, height: height ?? fitting.height)
    }
}

struct SheetContent: View {
    @Environment(AppModel.self) private var model
    @Environment(\.isWide) private var isWide
    let current: Sheet
    @Binding var sheet: Sheet?
    @State private var measured: CGFloat = 0

    var body: some View {
        sizedForDevice
            .onPreferenceChange(SheetHeight.self) { [$measured] in $measured.wrappedValue = $0 }
    }

    @ViewBuilder private var sizedForDevice: some View {
        if isWide {
            let size = current.size
            sized
                .frame(
                    minWidth: 0, idealWidth: size.width, maxWidth: .infinity,
                    minHeight: 0, idealHeight: size.height, maxHeight: .infinity
                )
                .presentationSizing(SheetSizing(width: size.width, height: size.height))
                .glassDialog()
        } else if detents == [.large] {
            sized
                .presentationDetents(detents)
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.sheet)
        } else {
            // 배경을 칠하면 화면 일부만 덮는 시트의 유리가 사라진다.
            sized
                .presentationDetents(detents)
                .presentationDragIndicator(.visible)
        }
    }

    private var sized: some View {
        content
            .font(.panel)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .interactiveDismissDisabled(current.holdsInput)
    }

    @ViewBuilder private var content: some View {
        switch current {
        case .day(let day): DaySheet(day: day, sheet: $sheet)
        case .list: ListSheet(sheet: $sheet)
        case .settings: SettingsView(sheet: $sheet)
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
            ProgressView("파일을 읽는 중…").frame(maxHeight: .infinity)
        case .importReview(let review):
            ImportReviewView(
                title: review.title, review: .init(review.result, in: model.workspace),
                sheet: $sheet)
        }
    }

    private var detents: Set<PresentationDetent> {
        switch current {
        case .day: [.height(measured > 0 ? measured : 300)]
        case .detail: [.height(measured > 0 ? measured : 664)]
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

    /// 아이패드에서 뜨는 창의 크기. 높이가 `nil`이면 내용에 맞춘다.
    fileprivate var size: (width: CGFloat, height: CGFloat?) {
        switch self {
        case .settings: (width: 820, height: 600)
        case .presets: (width: 660, height: 730)
        case .importing: (width: 320, height: 200)
        case .priceHistory: (width: 540, height: 560)
        case .edit, .add: (width: 540, height: 730)
        case .detail, .day: (width: 540, height: nil)
        case .list, .importReview: (width: 540, height: 664)
        }
    }
}
