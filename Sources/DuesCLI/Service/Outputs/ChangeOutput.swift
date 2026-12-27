import DuesData
import Foundation

struct ChangeOutput: Encodable {
    /// `false`면 dry run이라 저장하지 않았다.
    let saved: Bool
    let subscription: SubscriptionOutput
}
