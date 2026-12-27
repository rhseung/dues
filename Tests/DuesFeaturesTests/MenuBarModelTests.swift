import DuesCore
import DuesData
import DuesFeatures
import Testing

@MainActor @Suite struct MenuBarModelTests {
    @Test func upcomingChargesComeInOrder() throws {
        var trial = try draft("Trial", start: "2026-12-20")
        trial.trialEndDay = try day("2026-12-27")
        let menuBar = MenuBarModel(in: try makeWorkspace(draft(), trial))
        let upcoming = menuBar.upcoming(3)
        #expect(upcoming.map(\.subscription.name) == ["Trial", "Netflix", "Trial"])
        #expect(upcoming.map(\.endsTrial) == [true, false, false])
        #expect(upcoming.first?.charge.day == (try day("2026-12-27")))
    }

    @Test func totalsSplitTheMonthAtToday() throws {
        let menuBar = MenuBarModel(
            in: try makeWorkspace(
                draft(), draft("Today", won(5_000), start: "2026-01-25"),
                draft("Later", won(3_000), start: "2026-01-31")))
        #expect(menuBar.month == (try day("2026-12-25")).yearMonth)
        #expect(menuBar.remaining.money == won(8_000))
        #expect(menuBar.monthTotal.money == won(25_000))
    }

    @Test func countsEverySubscriptionEvenWhenAListIsChosen() throws {
        let workspace = try makeWorkspace(draft())
        workspace.listFilter = try #require(workspace.library.lists.first).id
        #expect(workspace.visibleSubscriptions.isEmpty)
        #expect(MenuBarModel(in: workspace).upcoming(1).count == 1)
        #expect(MenuBarModel(in: workspace).monthTotal.money == won(17_000))
    }
}
