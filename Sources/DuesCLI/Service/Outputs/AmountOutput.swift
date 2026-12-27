import DuesCore
import Foundation

struct AmountOutput: Encodable {
    let amount: String
    let currency: String

    init(_ money: Money) {
        amount = money.plainText
        currency = money.currency.rawValue
    }

    var text: String { "\(amount) \(currency)" }
}
