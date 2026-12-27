import ArgumentParser
import DuesCore
import DuesData
import Foundation

extension Service {
    func importFile(_ url: URL, allowDuplicate: Bool, dryRun: Bool) async throws -> ImportOutput {
        let library = try store.library()
        let result = try await ImportFile.read(url, into: library, today: today)
        var added: [ImportCandidate] = []
        var skipped = result.skipped.map {
            ImportOutput.Skipped(line: $0.line, reason: $0.reason)
        }
        for candidate in result.candidates {
            let name = candidate.draft.name
            if candidate.needsPrice {
                skipped.append(.init(line: nil, reason: "\(name): 금액을 찾지 못했어요"))
            } else if candidate.isExisting, !allowDuplicate {
                skipped.append(.init(line: nil, reason: "\(name): 이미 있는 구독이에요"))
            } else {
                added.append(candidate)
            }
        }
        if !dryRun { try store.add(added, now: now()) }
        return ImportOutput(
            saved: !dryRun, added: added.map(ImportOutput.Item.init), skipped: skipped)
    }
}
