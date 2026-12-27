import DuesData
import Foundation

struct DetailOutput: Encodable {
    let subscription: SubscriptionOutput
    let priceHistory: [PriceOutput]
    let monthlyEquivalent: AmountOutput
    let totalSpent: TotalOutput
}
