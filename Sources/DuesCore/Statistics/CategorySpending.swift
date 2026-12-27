import Foundation

public struct CategorySpending: Hashable, Sendable {
    public let categoryID: UUID?
    public let total: Total
    public let subscriptionIDs: Set<UUID>
}

extension CategorySpending {
    public func percent(of year: YearlySpending) -> Int {
        let whole = year.total.money.minorUnits
        guard whole > 0 else { return 0 }
        let ratio = Decimal(total.money.minorUnits) * 100 / Decimal(whole)
        return ratio.roundedToInteger.map(Int.init) ?? 0
    }
}
