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

// 배포한 스키마는 고치지 않는다. 고치면 이미 저장된 파일이 어느 버전인지 알 수 없어 열지 못한다.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            SubscriptionRecord.self, SchemaV1.PriceChangeRecord.self, SchemaV1.ListRecord.self,
            SchemaV1.CategoryRecord.self, SchemaV1.PaymentMethodRecord.self,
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
        var createdAt = Date.distantPast
        var updatedAt = Date.distantPast

        init(id: UUID, createdAt: Date) {
            self.id = id
            self.createdAt = createdAt
        }
    }
}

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

typealias SubscriptionRecord = SchemaV4.SubscriptionRecord
typealias PriceChangeRecord = SchemaV1.PriceChangeRecord
typealias ListRecord = SchemaV1.ListRecord
typealias CategoryRecord = SchemaV1.CategoryRecord
typealias PaymentMethodRecord = SchemaV3.PaymentMethodRecord
typealias PreferenceRecord = SchemaV1.PreferenceRecord

enum MigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self]
    }
    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self),
            .lightweight(fromVersion: SchemaV3.self, toVersion: SchemaV4.self),
        ]
    }
}
