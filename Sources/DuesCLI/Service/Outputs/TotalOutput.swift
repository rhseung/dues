import DuesCore
import Foundation

struct TotalOutput: Encodable {
    let amount: String
    let currency: String
    /// 환율이 없어 합계에서 빠진 통화.
    let missingRates: [String]

    init(_ total: Total) {
        amount = total.money.plainText
        currency = total.money.currency.rawValue
        missingRates = total.missingRates.map(\.rawValue).sorted()
    }

    var text: String {
        missingRates.isEmpty
            ? "\(amount) \(currency)"
            : "\(amount) \(currency) (환율이 없어 빠진 통화: \(missingRates.joined(separator: ", ")))"
    }
}
