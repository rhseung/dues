import DuesCore
import Foundation

public enum StoreError: Error, Hashable, Sendable {
    case notFound(UUID)
    case duplicate(name: String, startDay: CalendarDay, existing: UUID)
    case invalid([SubscriptionDraft.Problem])
    case emptyName
}
