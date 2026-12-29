import DuesCore
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct SubscriptionTableModelTests {
    /// 시작일이 9, 20, 1일이라 다음 결제는 Spotify, Netflix, Adobe 차례다.
    private func makeTable() throws -> SubscriptionTableModel {
        var spotify = try draft("Spotify", won(9_000), start: "2026-01-01")
        spotify.people = 3
        spotify.notes = "가족 요금제"
        var adobe = try draft("Adobe", won(240_000), start: "2026-01-20")
        adobe.cycle = .yearly
        return SubscriptionTableModel(
            in: try makeWorkspace(draft(), spotify, adobe),
            labels: .init(
                cycle: { $0 == .yearly ? "연간" : "월간" }, phase: { "\($0)" },
                category: { $0?.name ?? "없음" }))
    }

    private func names(
        _ table: SubscriptionTableModel, by column: SubscriptionColumn, isDescending: Bool = false
    ) -> [String] {
        table.rows(sortedBy: column, isDescending: isDescending).map(\.name)
    }

    @Test func sortsByTheChosenColumn() throws {
        let table = try makeTable()
        #expect(names(table, by: .name) == ["Adobe", "Netflix", "Spotify"])
        #expect(names(table, by: .amount) == ["Spotify", "Netflix", "Adobe"])
        #expect(names(table, by: .next) == ["Spotify", "Netflix", "Adobe"])
        #expect(names(table, by: .cycle).first == "Adobe")
        #expect(names(table, by: .next, isDescending: true) == ["Adobe", "Netflix", "Spotify"])
    }

    @Test func subscriptionsWithNothingLeftToPayComeLast() throws {
        var ended = try draft("Ended")
        ended.endDay = try day("2026-12-01")
        let table = SubscriptionTableModel(
            in: try makeWorkspace(ended, draft()),
            labels: .init(cycle: { _ in "" }, phase: { _ in "" }, category: { _ in "" }))
        let rows = table.rows(sortedBy: .next, isDescending: false)
        #expect(rows.map(\.name) == ["Netflix", "Ended"])
        #expect(rows.last?.next == nil)
    }

    @Test func rowsShowMyShareAndTheGivenLabels() throws {
        let rows = try makeTable().rows(sortedBy: .name, isDescending: false)
        #expect(rows.map(\.price) == [won(240_000), won(17_000), won(3_000)])
        #expect(rows.map(\.cycle) == ["연간", "월간", "월간"])
        #expect(Set(rows.map(\.category)) == ["없음"])
        #expect(Set(rows.map(\.categoryColorHex)) == [DuesCore.Category.defaultColorHex])
    }

    @Test func searchesNamesCategoriesAndNotes() throws {
        let table = try makeTable()
        table.query = "net"
        #expect(names(table, by: .name) == ["Netflix"])
        table.query = "가족"
        #expect(names(table, by: .name) == ["Spotify"])
        table.query = "없음"
        #expect(names(table, by: .name).count == 3)
        table.query = "없는 구독"
        #expect(names(table, by: .name).isEmpty)
        #expect(table.isFiltered)
    }

    @Test func summaryFollowsTheKindButNotTheQuery() throws {
        let table = try makeTable()
        #expect(!table.isFiltered)
        #expect(table.summary.count == 3)
        #expect(table.summary.monthlyEquivalent.money == won(17_000 + 3_000 + 20_000))
        table.query = "Netflix"
        #expect(table.summary.count == 3)
        table.kind = .shared
        #expect(table.summary.count == 1)
        #expect(table.summary.activeCount == 1)
        #expect(table.summary.monthlyEquivalent.money == won(3_000))
    }
}
