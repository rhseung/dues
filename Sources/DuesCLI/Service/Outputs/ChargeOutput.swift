import DuesData
import Foundation

struct ChargeOutput: Encodable {
    let subscriptionId: String
    let name: String
    let date: String
    let amount: String
    let currency: String

    var line: String { "\(date)\t\(name)\t\(amount) \(currency)" }
}
