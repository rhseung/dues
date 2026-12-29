import DuesData
import Foundation

/// 보여 주는 방법은 기기마다 달라서 `show()`는 각 앱에 있다.
struct AppAlert {
    let title: String
    let message: String

    init(title: LocalizedStringResource, message: LocalizedStringResource) {
        self.init(title: title, detail: String(localized: message))
    }

    /// `detail`은 시스템이 준 오류 설명처럼 이미 완성된 글이다.
    init(title: LocalizedStringResource, detail: String) {
        self.title = String(localized: title)
        message = detail
    }

    init(_ error: any Error) {
        switch error {
        case StoreError.duplicate(let name, let day, _):
            self.init(
                title: .alertDuplicateTitle, message: .alertDuplicateMessage(name, day.longText))
        case StoreError.notFound:
            self.init(title: .alertNotFoundTitle, message: .alertNotFoundMessage)
        case ImportError.unreadable:
            self.init(title: .alertUnreadableTitle, message: .alertUnreadableMessage)
        case ImportError.recognitionFailed:
            self.init(title: .alertRecognitionTitle, message: .alertRecognitionMessage)
        case ImportError.missingColumn(let column):
            self.init(
                title: .alertMissingColumnTitle(String(localized: column.label)),
                message: .alertMissingColumnMessage)
        case ImportError.nothingFound:
            self.init(title: .alertNothingFoundTitle, message: .alertNothingFoundMessage)
        case ImportError.newerBackup:
            self.init(title: .alertNewerBackupTitle, message: .alertNewerBackupMessage)
        case StoreError.invalid, StoreError.emptyName:
            self.init(title: .alertInvalidTitle, message: .alertInvalidMessage)
        default:
            self.init(title: .alertUnknownTitle, detail: error.localizedDescription)
        }
    }
}
