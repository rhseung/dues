import DuesCore
import DuesData
import DuesFeatures
import Foundation
import Testing

@MainActor @Suite struct PriceChangeModelTests {
    @Test func addsAPriceInTheCurrentCurrency() throws {
        let workspace = try makeWorkspace(
            draft("iCloud+", Money(minorUnits: 299, currency: .usd)))
        let subscription = try #require(workspace.library.subscriptions.first)
        let form = PriceChangeModel(subscription, in: workspace)
        #expect(form.currency == .usd)
        #expect(form.day == workspace.today)
        #expect(!form.canAdd && !form.add())
        form.amountText = "-1"
        #expect(!form.canAdd)
        form.amountText = "3.99"
        form.day = try day("2026-05-01")
        #expect(form.add())
        let price = Money(minorUnits: 399, currency: .usd)
        #expect(
            workspace.library.subscriptions.first?.prices.changes
                == [PriceChange(effectiveDay: try day("2026-05-01"), price: price)])
    }
}
