import DuesCore
import DuesData
import DuesFeatures
import Testing

@MainActor @Suite struct StatsModelTests {
    @Test func yearsRunFromTheFirstSubscriptionToNextYear() throws {
        let workspace = try makeWorkspace(draft(start: "2024-05-01"), draft("Spotify"))
        #expect(StatsModel(in: workspace).years == [2027, 2026, 2025, 2024])
        #expect(StatsModel(in: try makeWorkspace()).years == [2027, 2026])
    }

    @Test func showsThisYearUntilAnotherIsChosen() throws {
        let workspace = try makeWorkspace(draft(start: "2025-07-01"))
        let stats = StatsModel(in: workspace)
        #expect(stats.spending.year == 2026)
        #expect(stats.spending.total.money == won(12 * 17_000))
        #expect(stats.growthPercent(of: stats.spending) == 100)
        #expect(stats.isForecast(stats.spending))

        workspace.today = try day("2027-01-01")
        #expect(stats.year == 2027)

        stats.year = 2025
        #expect(stats.spending.total.money == won(6 * 17_000))
        #expect(stats.growthPercent(of: stats.spending) == nil)
        #expect(!stats.isForecast(stats.spending))
    }

    @Test func countsOnlyTheChosenList() throws {
        let workspace = try makeWorkspace(draft())
        workspace.listFilter = try #require(workspace.library.lists.first).id
        #expect(StatsModel(in: workspace).spending.total.money == won(0))
    }
}
