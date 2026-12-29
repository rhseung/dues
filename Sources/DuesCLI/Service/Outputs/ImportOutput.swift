import ArgumentParser
import DuesCLIText
import DuesCore
import DuesData
import Foundation

struct ImportOutput: Encodable {
    struct Item: Encodable {
        let name: String
        let amount: String
        let currency: String
        let cycle: String
        let startDate: String
        let category: String?
    }

    struct Skipped: Encodable {
        /// 이미지에는 줄 번호가 없다.
        let line: Int?
        let reason: CLIText
    }

    let saved: Bool
    let added: [Item]
    let skipped: [Skipped]

    var text: String {
        let verb = String.shown(saved ? "change.added" : "change.not-saved")
        let lines = added.map {
            [verb, $0.name, "\($0.amount) \($0.currency)", $0.cycle, $0.startDate]
                .joined(separator: "\t")
        }
        let notes = skipped.map { skip in
            let line = skip.line.map { String.shown("change.line", String($0)) }
            return [String.shown("change.skipped"), line, skip.reason.string()]
                .compactMap(\.self).joined(separator: "\t")
        }
        return (lines + notes).joined(separator: "\n")
    }
}

extension ImportOutput.Item {
    init(_ candidate: ImportCandidate) {
        let draft = candidate.draft
        self.init(
            name: draft.name, amount: draft.price.plainText,
            currency: draft.price.currency.rawValue, cycle: draft.cycle.text,
            startDate: draft.startDay.iso, category: candidate.categoryName)
    }
}
