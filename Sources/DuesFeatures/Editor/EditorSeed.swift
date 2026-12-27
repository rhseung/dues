import DuesCore
import DuesData
import Foundation

/// 추가 화면을 열 때 미리 채울 값.
public struct EditorSeed: Hashable, Sendable {
    public var preset: ServicePreset?
    public var name: String
    public var startDay: CalendarDay

    public init(preset: ServicePreset? = nil, name: String = "", startDay: CalendarDay) {
        self.preset = preset
        self.name = name
        self.startDay = startDay
    }

    @MainActor
    func draft(in workspace: Workspace) -> SubscriptionDraft {
        let library = workspace.library
        var draft = SubscriptionDraft(
            name: preset?.name ?? name, price: .zero(library.preferences.baseCurrency),
            cycle: preset?.billsYearly == true ? .yearly : .monthly, startDay: startDay)
        draft.listID = workspace.listFilter ?? library.lists.first?.id
        if let preset { draft.fill(from: preset, in: library) }
        return draft
    }
}
