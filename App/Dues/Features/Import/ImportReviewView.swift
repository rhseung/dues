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
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if !fresh.isEmpty { listHeader.padding(.horizontal, Spacing.card) }
                    GroupPanel {
                        ForEach(candidates) { row($0) }
                    }
                    ForEach(skipped, id: \.self) { skip in
                        Label(
                            "\(skip.line)번째 줄: \(skip.reason)",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.system(size: 12)).foregroundStyle(Color.increase)
                    }
                }
                .padding(.horizontal, Spacing.edge)
                .padding(.bottom, Spacing.edge)
            }
            .fadingScroll()
            footer
        }
        .frame(width: 440, height: 520)
    }

    private var fresh: [ImportCandidate] { candidates.filter { !$0.isExisting } }

    private var header: some View {
        VStack(spacing: 5) {
            Image(systemName: "square.and.arrow.down")
                .font(.system(size: 18, weight: .semibold)).foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .background(Color.control, in: .rect(cornerRadius: 10))
                .accessibilityHidden(true)
            Text("\(title)에서 가져오기").font(.system(size: 16, weight: .bold)).padding(.top, 5)
            Text("구독 \(candidates.count)개를 찾았어요. 추가할 항목을 고르세요.")
                .font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .padding(.vertical, Spacing.edge)
    }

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
        .font(.system(size: 12, weight: .semibold))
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
            .toggleStyle(.checkbox)
            .labelsHidden()
            .disabled(candidate.isExisting || price(of: candidate) == nil)
            ServiceIconView(icon: draft.icon, name: draft.name, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                HStack(spacing: 8) {
                    if !candidate.isExisting { Text(candidate.draft.cycle.label) }
                    if let note = note(candidate) { Text(note) }
                }
                .font(.system(size: 11.5)).foregroundStyle(.secondary)
            }
            Spacer()
            if candidate.needsPrice, !candidate.isExisting {
                TextField("금액", text: price(candidate), prompt: Text("금액 입력"))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
            } else if !candidate.needsPrice {
                Text(model.text(draft.price)).font(.system(size: 13, weight: .semibold))
            }
        }
        .tallPanelRow()
        .opacity(candidate.isExisting ? 0.5 : 1)
    }

    private func note(_ candidate: ImportCandidate) -> String? {
        if candidate.isExisting { return "이미 추가됨" }
        if candidate.assumesToday { return "결제일이 없어 오늘로 넣어요" }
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

    private var footer: some View {
        VStack(spacing: 10) {
            Text("가져온 뒤에 결제일과 카테고리를 고칠 수 있어요.")
                .font(.system(size: 11.5)).foregroundStyle(.secondary)
            HStack {
                Button("취소") { sheet = nil }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("\(selected.count)개 추가", action: add)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(selected.isEmpty)
            }
            .controlSize(.large)
        }
        .padding(Spacing.edge)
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
