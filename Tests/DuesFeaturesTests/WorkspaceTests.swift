import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct WorkspaceTests {
    @Test func failuresAreReportedOnceAndChangeNothing() throws {
        let workspace = try makeWorkspace(draft())
        var errors: [any Error] = []
        var changes = 0
        workspace.onError = { errors.append($0) }
        workspace.onChange = { changes += 1 }
        #expect(workspace.perform { try $0.add(try draft()) } == nil)
        #expect(errors.count == 1)
        #expect(changes == 0)
        #expect(workspace.perform { try $0.add(try draft("Spotify")) } != nil)
        #expect(changes == 1)
        workspace.reload()
        #expect(changes == 1)
    }

    @Test func removingTheChosenListShowsEverything() throws {
        let workspace = try makeWorkspace(draft())
        let list = try #require(workspace.library.lists.first)
        workspace.listFilter = list.id
        #expect(workspace.visibleSubscriptions.isEmpty)
        workspace.perform { try $0.removeList(list.id) }
        #expect(workspace.listFilter == nil)
        #expect(workspace.visibleSubscriptions.count == 1)
    }
}
