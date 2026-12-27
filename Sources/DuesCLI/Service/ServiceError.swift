import DuesCore
import DuesData
import Foundation

struct ServiceError: Error, Equatable, Encodable {
    enum Code: String, Encodable {
        case failure
        case notFound = "not_found"
        case conflict
        case invalidInput = "invalid_input"

        var exitCode: Int32 {
            switch self {
            case .failure: 1
            case .notFound: 3
            case .conflict: 4
            case .invalidInput: 64
            }
        }
    }

    let code: Code
    let message: String
    var hint: String?

    static func invalid(_ message: String, hint: String? = nil) -> ServiceError {
        ServiceError(code: .invalidInput, message: message, hint: hint)
    }

    static func notFound(_ id: String) -> ServiceError {
        ServiceError(
            code: .notFound, message: "구독을 찾을 수 없습니다: \(id)",
            hint: "dues list로 id를 확인하세요.")
    }

    init(code: Code, message: String, hint: String? = nil) {
        self.code = code
        self.message = message
        self.hint = hint
    }

    init(_ error: any Error) {
        switch error {
        case let error as ServiceError: self = error
        case StoreError.notFound(let id): self = .notFound(id.uuidString)
        case StoreError.duplicate(let name, let day, let existing):
            self.init(
                code: .conflict, message: "\(name) 구독이 \(day.iso) 시작으로 이미 있습니다.",
                hint: "기존 구독은 \(existing.uuidString)입니다. 따로 추가하려면 allow-duplicate를 켜세요.")
        case StoreError.invalid(let problems):
            self = .invalid(problems.map(\.message).joined(separator: " "))
        case StoreError.emptyName: self = .invalid("이름이 비어 있습니다.")
        case ImportError.unreadable: self = .invalid("파일을 읽을 수 없습니다.")
        case ImportError.recognitionFailed:
            self.init(code: .failure, message: "이미지의 글자를 읽지 못했습니다.", hint: "잠시 뒤 다시 시도하세요.")
        case ImportError.missingColumn(let column):
            self = .invalid(
                "\(column) 열이 없습니다.", hint: "첫 줄에 이름과 금액 열의 제목이 있어야 합니다.")
        case ImportError.nothingFound: self = .invalid("파일에서 구독을 찾지 못했습니다.")
        case CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile:
            self = .invalid("파일이 없습니다.")
        default: self.init(code: .failure, message: error.localizedDescription)
        }
    }
}

extension SubscriptionDraft.Problem {
    fileprivate var message: String {
        switch self {
        case .emptyName: "이름이 비어 있습니다."
        case .negativePrice: "금액은 0보다 작을 수 없습니다."
        case .trialEndsBeforeStart: "체험 종료일이 시작일보다 빠릅니다."
        case .endsBeforeStart: "종료일이 시작일보다 빠릅니다."
        case .badReminder: "알림은 0일 전부터 30일 전까지 정할 수 있습니다."
        case .badPeople: "인원은 1명부터 20명까지 정할 수 있습니다."
        }
    }
}
