import DuesCLIText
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
    let message: CLIText
    var hint: CLIText?

    static func invalid(_ message: CLIText, hint: CLIText? = nil) -> ServiceError {
        ServiceError(code: .invalidInput, message: message, hint: hint)
    }

    static func notFound(_ id: String) -> ServiceError {
        ServiceError(
            code: .notFound, message: .copy("error.not-found", id),
            hint: .copy("error.not-found-hint"))
    }

    init(code: Code, message: CLIText, hint: CLIText? = nil) {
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
                code: .conflict, message: .copy("error.duplicate", name, day.iso),
                hint: .copy("error.duplicate-hint", existing.uuidString))
        case StoreError.invalid(let problems):
            self = .invalid(.sentences(problems.map(\.message)))
        case StoreError.emptyName: self = .invalid(.copy("error.empty-name"))
        case ImportError.unreadable: self = .invalid(.copy("error.unreadable"))
        case ImportError.recognitionFailed:
            self.init(
                code: .failure, message: .copy("error.recognition"),
                hint: .copy("error.recognition-hint"))
        case ImportError.missingColumn(let column):
            self = .invalid(column.missing, hint: .copy("error.missing-column-hint"))
        case ImportError.nothingFound: self = .invalid(.copy("error.nothing-found"))
        case CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile:
            self = .invalid(.copy("error.no-file"))
        default: self.init(code: .failure, message: .verbatim(error.localizedDescription))
        }
    }
}

extension ImportError.Column {
    fileprivate var missing: CLIText {
        switch self {
        case .name: .copy("error.missing-name-column")
        case .amount: .copy("error.missing-amount-column")
        }
    }
}

extension SubscriptionDraft.Problem {
    fileprivate var message: CLIText {
        switch self {
        case .emptyName: .copy("error.empty-name")
        case .negativePrice: .copy("error.negative-price")
        case .trialEndsBeforeStart: .copy("error.trial-order")
        case .endsBeforeStart: .copy("error.end-order")
        case .badReminder: .copy("error.reminder-range")
        case .badPeople: .copy("error.people-range")
        }
    }
}
