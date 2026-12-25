import DuesData
import SwiftUI

struct ImportReviewView: View {
    @Environment(AppModel.self) private var model
    let title: String
    let skipped: [ImportResult.Skipped]
    @Binding var sheet: Sheet?
    @State private var candidates: [ImportCandidate]
    @State private var selected: Set<UUID>
    @State private var prices: [UUID: String] = [:]

    init(review: ImportReview, sheet: Binding<Sheet?>) {
        title = review.title
        skipped = review.result.skipped
        _sheet = sheet
        // 이미 있는 구독은 고를 수 없어 아래에 모은다.
        let candidates = review.result.candidates
        _candidates = State(
            initialValue: candidates.filter { !$0.isExisting } + candidates.filter(\.isExisting))
        _selected = State(
            initialValue: Set(candidates.filter { !$0.isExisting && !$0.needsPrice }.map(\.id)))
    }

    var body: some View {
        ImportReviewChrome(
            title: "\(title)에서 가져오기", summary: "구독 \(candidates.count)개를 찾았어요",
            chosen: selected.count, cancel: { sheet = nil }, add: add,
            content: {
                if !fresh.isEmpty { listHeader.padding(.horizontal, Spacing.card) }
                GroupPanel {
                    ForEach(candidates) { row($0) }
                }
                ForEach(skipped, id: \.self) { skip in
                    Label(
                        "\(skip.line)번째 줄: \(skip.reason)",
                        systemImage: "exclamationmark.triangle"
                    )
                    .font(.panelNote).foregroundStyle(Color.increase)
                }
            }
        )
    }

    private var fresh: [ImportCandidate] { candidates.filter { !$0.isExisting } }

    private var listHeader: some View {
        HStack {
            Text("새 구독 \(fresh.count)개").foregroundStyle(.secondary)
            Spacer()
            let addable = Set(fresh.filter { price(of: $0) != nil }.map(\.id))
            let hasAll = !addable.isEmpty && selected == addable
            Button(hasAll ? "모두 해제" : "모두 선택") { selected = hasAll ? [] : addable }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .disabled(addable.isEmpty)
        }
        .font(.panelNote.weight(.semibold))
    }

    private func row(_ candidate: ImportCandidate) -> some View {
        let draft = candidate.draft
        return HStack(spacing: 10) {
            Toggle(
                draft.name,
                isOn: Binding(
                    get: { selected.contains(candidate.id) },
                    set: { isOn in
                        if isOn {
                            selected.insert(candidate.id)
                        } else {
                            selected.remove(candidate.id)
                        }
                    })
            )
            .checkToggle()
            .labelsHidden()
            .disabled(candidate.isExisting || price(of: candidate) == nil)
            ServiceIconView(icon: draft.icon, name: draft.name, size: Metrics.candidateIcon)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.name).font(.panel.weight(.semibold)).lineLimit(1)
                HStack(spacing: 8) {
                    if !candidate.isExisting { Text(candidate.draft.cycle.label) }
                    if let note = note(candidate) { Text(note) }
                }
                .font(.rowCaption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if candidate.needsPrice, !candidate.isExisting {
                TextField("금액", text: price(candidate), prompt: Text("금액 입력"))
                    .amountKeyboard()
                    .fontDesign(.rounded)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
            } else if !candidate.needsPrice {
                Text(model.text(draft.price)).font(.panel.weight(.semibold)).fontDesign(.rounded)
            }
        }
        .frame(height: Metrics.candidateRow)
        .opacity(candidate.isExisting ? 0.5 : 1)
    }

    private func note(_ candidate: ImportCandidate) -> String? {
        if candidate.isExisting { return "이미 추가됨" }
        if candidate.assumesToday { return "첫 결제일 오늘" }
        let next = candidate.draft.makeSubscription(id: candidate.id).nextCharge(from: model.today)
        return next.map { "다음 결제 \($0.day.shortText)" }
    }

    private func price(_ candidate: ImportCandidate) -> Binding<String> {
        Binding(
            get: { prices[candidate.id] ?? "" },
            set: { text in
                prices[candidate.id] = text
                if price(of: candidate) == nil {
                    selected.remove(candidate.id)
                } else {
                    selected.insert(candidate.id)
                }
            })
    }

    private func price(of candidate: ImportCandidate) -> Money? {
        guard candidate.needsPrice else { return candidate.draft.price }
        let text = (prices[candidate.id] ?? "").replacing(",", with: "")
        return Decimal(strict: text).flatMap { Money($0, candidate.draft.price.currency) }
    }

    private func add() {
        let chosen = candidates.filter { selected.contains($0.id) }.compactMap { candidate in
            price(of: candidate).map { price in
                var candidate = candidate
                candidate.draft.price = price
                if candidate.listName == nil { candidate.draft.listID = model.listFilter }
                return candidate
            }
        }
        if model.perform({ try $0.add(chosen) }) != nil { sheet = nil }
    }
}
