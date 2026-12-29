import ArgumentParser
import DuesCLIText
import DuesCore
import DuesData
import Foundation

extension Service {
    func importFile(_ url: URL, allowDuplicate: Bool, dryRun: Bool) async throws -> ImportOutput {
        let library = try store.library()
        let result = try await ImportFile.read(url, into: library, today: today)
        var added: [ImportCandidate] = []
        var skipped = result.skipped.map {
            ImportOutput.Skipped(line: $0.line, reason: CLIText($0.reason))
        }
        for candidate in result.candidates {
            let name = candidate.draft.name
            if candidate.needsPrice {
                skipped.append(.init(line: nil, reason: .copy("skipped.price-not-found", name)))
            } else if candidate.isExisting, !allowDuplicate {
                skipped.append(.init(line: nil, reason: .copy("skipped.existing", name)))
            } else {
                added.append(candidate)
            }
        }
        if !dryRun { try store.add(added, now: now()) }
        return ImportOutput(
            saved: !dryRun, added: added.map(ImportOutput.Item.init), skipped: skipped)
    }
}

extension CLIText {
    fileprivate init(_ reason: ImportResult.Skipped.Reason) {
        self =
            switch reason {
            case .noName: .copy("skipped.no-name")
            case .noAmount(let name): .copy("skipped.no-amount", name)
            case .badAmount(let name, let text): .copy("skipped.bad-amount", name, text)
            case .badCycle(let name, let text): .copy("skipped.bad-cycle", name, text)
            case .badDay(let name, let text): .copy("skipped.bad-day", name, text)
            case .badPeople(let name, let text): .copy("skipped.bad-people", name, text)
            case .badOrder(let name): .copy("skipped.bad-order", name)
            }
    }
}
