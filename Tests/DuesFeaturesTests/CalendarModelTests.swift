import DuesCore
import DuesData
import DuesFeatures
import Testing

@MainActor @Suite struct CalendarModelTests {
    @Test func groupsAMonthByDay() throws {
        let calendar = CalendarModel(
            in: try makeWorkspace(
                draft(), draft("Same", won(3_000)), draft("Notion", start: "2026-01-04")))
        let ninth = try day("2026-12-09")
        let month = calendar.charges(in: ninth.yearMonth)
        #expect(month.month == ninth.yearMonth)
        #expect(month.total.money == won(37_000))
        #expect(month.charges(on: ninth).count == 2)
        #expect(month.charges(on: ninth.adding(days: 1)).isEmpty)
        #expect(calendar.charges(on: ninth) == month.charges(on: ninth))
        #expect(calendar.total(of: month.charges(on: ninth)).money == won(20_000))
    }

    @Test func showsOnlyTheChosenList() throws {
        let workspace = try makeWorkspace(draft())
        workspace.listFilter = try #require(workspace.library.lists.first).id
        #expect(CalendarModel(in: workspace).charges(on: try day("2026-12-09")).isEmpty)
    }
}
