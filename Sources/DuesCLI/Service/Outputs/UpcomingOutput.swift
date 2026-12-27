import DuesData
import Foundation

struct UpcomingOutput: Encodable {
    let from: String
    let through: String
    let charges: [ChargeOutput]
    let total: TotalOutput
}
