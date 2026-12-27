import Foundation
import SwiftData

enum SchemaV3: VersionedSchema {
    static let versionIdentifier = Schema.Version(3, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            SchemaV2.SubscriptionRecord.self, SchemaV1.PriceChangeRecord.self,
            SchemaV1.ListRecord.self, SchemaV1.CategoryRecord.self, PaymentMethodRecord.self,
            SchemaV1.PreferenceRecord.self,
        ]
    }

    @Model final class PaymentMethodRecord {
        var id = UUID()
        var name = ""
        var last4: String?
        /// `nil`이면 순서에 따라 정한 색과 무늬를 쓴다.
        var colorHex: String?
        var pattern: String?
        var order = 0
        var isRemoved = false
        var updatedAt = Date.distantPast

        init(id: UUID) { self.id = id }
    }
}
