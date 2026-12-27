import DuesCore
import DuesData
import Foundation
import Observation

/// 가져온 구독을 고르는 화면의 상태.
@MainActor @Observable
public final class ImportReviewModel {
    /// 이미 있는 구독은 고를 수 없어 뒤에 모은다.
    public let candidates: [ImportCandidate]
    public let skipped: [ImportResult.Skipped]
    private var selected: Set<UUID>
    /// 원본에서 금액을 찾지 못한 구독에 직접 적은 금액.
    private var amountTexts: [UUID: String] = [:]

    private let workspace: Workspace

    public enum Note: Hashable, Sendable {
        case alreadyAdded
        case startsToday
        case nextCharge(CalendarDay)
    }

    public init(_ result: ImportResult, in workspace: Workspace) {
        self.workspace = workspace
        let candidates = result.candidates
        self.candidates = candidates.filter { !$0.isExisting } + candidates.filter(\.isExisting)
        skipped = result.skipped
        selected = Set(candidates.filter { !$0.isExisting && !$0.needsPrice }.map(\.id))
    }

    // MARK: - 읽기

    public var newCount: Int { candidates.count { !$0.isExisting } }
    public var selectedCount: Int { selected.count }
    public var canSelectAny: Bool { !selectable.isEmpty }
    public var hasSelectedAll: Bool { canSelectAny && selected == selectable }

    public func isSelected(_ candidate: ImportCandidate) -> Bool { selected.contains(candidate.id) }

    public func canSelect(_ candidate: ImportCandidate) -> Bool {
        !candidate.isExisting && price(of: candidate) != nil
    }

    public func amountText(of candidate: ImportCandidate) -> String {
        amountTexts[candidate.id] ?? ""
    }

    public func note(on candidate: ImportCandidate) -> Note? {
        if candidate.isExisting { return .alreadyAdded }
        if candidate.assumesToday { return .startsToday }
        return candidate.draft.makeSubscription(id: candidate.id)
            .nextCharge(from: workspace.today).map { .nextCharge($0.day) }
    }

    // MARK: - 바꾸기

    public func setSelected(_ isSelected: Bool, _ candidate: ImportCandidate) {
        if isSelected {
            selected.insert(candidate.id)
        } else {
            selected.remove(candidate.id)
        }
    }

    public func toggleAll() { selected = hasSelectedAll ? [] : selectable }

    /// 금액을 다 적으면 고른 것으로 치고, 지우면 뺀다.
    public func setAmountText(_ text: String, of candidate: ImportCandidate) {
        amountTexts[candidate.id] = text
        setSelected(price(of: candidate) != nil, candidate)
    }

    /// 고른 구독을 한 번에 추가한다. 저장했으면 `true`.
    public func add() -> Bool {
        let chosen = candidates.filter(isSelected).compactMap { candidate in
            price(of: candidate).map { price in
                var candidate = candidate
                candidate.draft.price = price
                if candidate.listName == nil { candidate.draft.listID = workspace.listFilter }
                return candidate
            }
        }
        return workspace.perform { try $0.add(chosen) } != nil
    }

    private var selectable: Set<UUID> { Set(candidates.filter(canSelect).map(\.id)) }

    private func price(of candidate: ImportCandidate) -> Money? {
        guard candidate.needsPrice else { return candidate.draft.price }
        return Money(typed: amountText(of: candidate), candidate.draft.price.currency)
    }
}
