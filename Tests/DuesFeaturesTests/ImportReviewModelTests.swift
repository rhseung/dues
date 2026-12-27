import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct ImportReviewModelTests {
    private func result() throws -> ImportResult {
        var existing = ImportCandidate(draft: try draft())
        existing.isExisting = true
        var priceless = ImportCandidate(draft: try draft("Spotify", won(0)))
        priceless.needsPrice = true
        priceless.assumesToday = true
        return ImportResult(
            candidates: [existing, ImportCandidate(draft: try draft("ChatGPT")), priceless])
    }

    @Test func existingSubscriptionsComeLastAndCannotBeChosen() throws {
        let review = ImportReviewModel(try result(), in: try makeWorkspace(draft()))
        #expect(review.candidates.map(\.draft.name) == ["ChatGPT", "Spotify", "Netflix"])
        #expect(review.candidates.map(review.canSelect) == [true, false, false])
        #expect(review.candidates.map(review.isSelected) == [true, false, false])
        #expect(review.newCount == 2)
        #expect(
            review.candidates.map(review.note)
                == [.nextCharge(try day("2027-01-09")), .startsToday, .alreadyAdded])
    }

    @Test func typingAnAmountChoosesTheSubscription() throws {
        let workspace = try makeWorkspace(draft())
        let review = ImportReviewModel(try result(), in: workspace)
        #expect(review.hasSelectedAll)
        let spotify = try #require(review.candidates.first { $0.needsPrice })
        review.setAmountText("만", of: spotify)
        #expect(!review.isSelected(spotify))
        review.setAmountText("11,990", of: spotify)
        #expect(review.isSelected(spotify) && review.hasSelectedAll)
        workspace.listFilter = workspace.library.lists.last?.id
        #expect(review.add())
        let added = try #require(workspace.library.subscriptions.first { $0.name == "Spotify" })
        #expect(added.prices.initial == won(11_990))
        #expect(added.listID == workspace.library.lists.last?.id)
        #expect(workspace.library.subscriptions.count == 3)
    }

    @Test func allCanBeClearedAndChosenAgain() throws {
        let review = ImportReviewModel(try result(), in: try makeWorkspace())
        review.toggleAll()
        #expect(review.selectedCount == 0)
        review.toggleAll()
        #expect(review.selectedCount == 1)
        #expect(!ImportReviewModel(ImportResult(), in: try makeWorkspace()).canSelectAny)
    }
}
