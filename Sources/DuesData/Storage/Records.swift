import Foundation
import SwiftData

// CloudKit 규칙: 모든 속성은 기본값이 있거나 optional이고 고유 제약이 없다. 운영 스키마는 지우거나
// 바꿀 수 없으므로 속성은 추가만 한다. 관계 대신 id를 저장하는 이유는 docs/decisions/0003.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            SubscriptionRecord.self, PriceChangeRecord.self, ListRecord.self, CategoryRecord.self,
            PaymentMethodRecord.self, PreferenceRecord.self,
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
        var createdAt = Date.distantPast
        var updatedAt = Date.distantPast

        init(id: UUID, createdAt: Date) {
            self.id = id
            self.createdAt = createdAt
        }
    }

    @Model final class PriceChangeRecord {
        var id = UUID()
        var subscriptionID = UUID()
        var effectiveDay = ""
        var amount: Int64 = 0
        var currency = ""
        var updatedAt = Date.distantPast

        init(subscriptionID: UUID, effectiveDay: String) {
            self.id = UUID()
            self.subscriptionID = subscriptionID
            self.effectiveDay = effectiveDay
        }
    }

    @Model final class ListRecord {
        var id = UUID()
        var name = ""
        var order = 0
        var isRemoved = false
        var updatedAt = Date.distantPast

        init(id: UUID) { self.id = id }
    }

    @Model final class CategoryRecord {
        var id = UUID()
        var name = ""
        var colorHex = ""
        var order = 0
        var isRemoved = false
        var updatedAt = Date.distantPast

        init(id: UUID) { self.id = id }
    }

    @Model final class PaymentMethodRecord {
        var id = UUID()
        var name = ""
        var last4: String?
        var order = 0
        var isRemoved = false
        var updatedAt = Date.distantPast

        init(id: UUID) { self.id = id }
    }

    @Model final class PreferenceRecord {
        var key = ""
        var value = ""
        var updatedAt = Date.distantPast

        init(key: String) { self.key = key }
    }
}

typealias SubscriptionRecord = SchemaV1.SubscriptionRecord
typealias PriceChangeRecord = SchemaV1.PriceChangeRecord
typealias ListRecord = SchemaV1.ListRecord
typealias CategoryRecord = SchemaV1.CategoryRecord
typealias PaymentMethodRecord = SchemaV1.PaymentMethodRecord
typealias PreferenceRecord = SchemaV1.PreferenceRecord

enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
