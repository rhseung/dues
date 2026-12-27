import Foundation
import SwiftData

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
