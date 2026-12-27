import Foundation
import SwiftData

enum SchemaV4: VersionedSchema {
    static let versionIdentifier = Schema.Version(4, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            SubscriptionRecord.self, SchemaV1.PriceChangeRecord.self, SchemaV1.ListRecord.self,
            SchemaV1.CategoryRecord.self, SchemaV3.PaymentMethodRecord.self,
            SchemaV1.PreferenceRecord.self,
        ]
    }

    @Model final class SubscriptionRecord {
        var id = UUID()
        var name = ""
        var initialAmount: Int64 = 0
        var currency = ""
        var cycle = ""
        var startDay = ""
        var trialEndDay: String?
        var endDay: String?
        var status = ""
        var statusDay: String?
        var listID: UUID?
        var categoryID: UUID?
        var paymentMethodID: UUID?
        var iconSymbol: String?
        var iconColor: String?
        /// `nil`이면 기본 알림, -1이면 끔, 0 이상이면 며칠 전.
        var reminderDays: Int?
        var notes = ""
        var cancelURL: String?
        var people = 1
        var iconImage: Data?
        var plannedCancelDay: String?
        var createdAt = Date.distantPast
        var updatedAt = Date.distantPast

        init(id: UUID, createdAt: Date) {
            self.id = id
            self.createdAt = createdAt
        }
    }
}
