import DuesData
import Foundation

struct SummaryOutput: Encodable {
    let month: String
    let total: TotalOutput
    let charges: [ChargeOutput]
    /// 활성 구독을 한 달 기준으로 바꾼 합계.
    let monthlyEquivalent: TotalOutput
}
