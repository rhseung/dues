import DuesCore
import SwiftUI

protocol NamedGrouping: Identifiable, Hashable where ID == UUID {
    var name: String { get set }
}

extension DuesCore.Category: NamedGrouping {}
extension SubscriptionList: NamedGrouping {}
extension PaymentMethod: NamedGrouping {}
