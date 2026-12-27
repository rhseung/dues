import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

func day(_ iso: String) throws -> CalendarDay { try #require(CalendarDay(iso: iso)) }

func won(_ amount: Int64) -> Money { Money(minorUnits: amount, currency: .krw) }

/// 임시 폴더에 저장하는 작업 공간. 오늘은 2026-12-25다.
@MainActor
func makeWorkspace(_ drafts: SubscriptionDraft...) throws -> Workspace {
    let directory = URL.temporaryDirectory.appending(path: "dues-tests/\(UUID().uuidString)")
    let workspace = Workspace(
        store: try DuesStore(directory: directory), today: try day("2026-12-25"))
    workspace.onError = { Issue.record($0) }
    for draft in drafts { try workspace.store.add(draft) }
    workspace.reload()
    return workspace
}

func draft(
    _ name: String = "Netflix", _ price: Money = won(17_000), start: String = "2026-01-09"
) throws -> SubscriptionDraft {
    SubscriptionDraft(name: name, price: price, cycle: .monthly, startDay: try day(start))
}
