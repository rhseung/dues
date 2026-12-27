import DuesData
import DuesFeatures
import SwiftUI

struct ImportReviewView: View {
    @Environment(AppModel.self) private var model
    let title: String
    @State private var review: ImportReviewModel
    @Binding var sheet: Sheet?

    init(title: String, review: ImportReviewModel, sheet: Binding<Sheet?>) {
        self.title = title
        _review = State(initialValue: review)
        _sheet = sheet
    }

    var body: some View {
        ImportReviewChrome(
            title: "\(title)에서 가져오기", summary: "구독 \(review.candidates.count)개를 찾았어요",
            chosen: review.selectedCount, cancel: { sheet = nil },
            add: { if review.add() { sheet = nil } },
            content: {
                if review.newCount > 0 { listHeader.padding(.horizontal, Spacing.card) }
                GroupPanel {
                    ForEach(review.candidates) { row($0) }
                }
                ForEach(review.skipped, id: \.self) { skip in
                    Label(
                        "\(skip.line)번째 줄: \(skip.reason)",
                        systemImage: "exclamationmark.triangle"
                    )
                    .font(.panelNote).foregroundStyle(Color.increase)
                }
            }
        )
    }

    private var listHeader: some View {
        HStack {
            Text("새 구독 \(review.newCount)개").foregroundStyle(.secondary)
            Spacer()
            Button(review.hasSelectedAll ? "모두 해제" : "모두 선택") { review.toggleAll() }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .disabled(!review.canSelectAny)
        }
        .font(.panelNote.weight(.semibold))
    }

    private func row(_ candidate: ImportCandidate) -> some View {
        let draft = candidate.draft
        return HStack(spacing: 10) {
            Toggle(
                draft.name,
                isOn: Binding(
                    get: { review.isSelected(candidate) },
                    set: { review.setSelected($0, candidate) })
            )
            .checkToggle()
            .labelsHidden()
            .disabled(!review.canSelect(candidate))
            ServiceIconView(icon: draft.icon, name: draft.name, size: Metrics.candidateIcon)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.name).font(.panel.weight(.semibold)).lineLimit(1)
                HStack(spacing: 8) {
                    if !candidate.isExisting { Text(candidate.draft.cycle.label) }
                    if let note = review.note(on: candidate) { Text(text(note)) }
                }
                .font(.rowCaption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            if candidate.needsPrice, !candidate.isExisting {
                TextField(
                    "금액",
                    text: Binding(
                        get: { review.amountText(of: candidate) },
                        set: { review.setAmountText($0, of: candidate) }),
                    prompt: Text("금액 입력")
                )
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

    private func text(_ note: ImportReviewModel.Note) -> String {
        switch note {
        case .alreadyAdded: "이미 추가됨"
        case .startsToday: "첫 결제일 오늘"
        case .nextCharge(let day): "다음 결제 \(day.shortText)"
        }
    }
}
