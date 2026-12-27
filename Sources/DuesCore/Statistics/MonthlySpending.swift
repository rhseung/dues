import Foundation

public struct MonthlySpending: Hashable, Sendable {
    public let month: YearMonth
    public let total: Total
    public let largest: Charge?
}
