import ArgumentParser
import DuesData
import Foundation

struct ImportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "import", abstract: "CSV나 App Store 구독 화면 이미지에서 구독을 가져옵니다.",
        discussion: """
            노션과 구글 시트는 CSV로 내보낸 파일을 읽습니다. 이름이 같은 구독이 있으면 건너뜁니다.
            먼저 --dry-run으로 결과를 확인하세요.
            """)

    @Argument(help: "CSV나 이미지 파일.", completion: .file()) var file: String
    @Flag(help: "이름이 같은 구독이 있어도 추가합니다.") var allowDuplicate = false
    @Flag(help: "저장하지 않고 결과만 봅니다.") var dryRun = false
    @OptionGroup var output: OutputOptions

    func run() async throws {
        let result = try await Service.open().importFile(
            URL(filePath: file), allowDuplicate: allowDuplicate, dryRun: dryRun)
        try output.write(result) { $0.text }
    }
}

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
        let reason: String
    }

    let saved: Bool
    let added: [Item]
    let skipped: [Skipped]

    var text: String {
        let verb = saved ? "추가함" : "저장하지 않음"
        let lines = added.map {
            [verb, $0.name, "\($0.amount) \($0.currency)", $0.cycle, $0.startDate]
                .joined(separator: "\t")
        }
        let notes = skipped.map { skip in
            "건너뜀\t" + (skip.line.map { "\($0)번째 줄\t" } ?? "") + skip.reason
        }
        return (lines + notes).joined(separator: "\n")
    }
}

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

extension ImportOutput.Item {
    fileprivate init(_ candidate: ImportCandidate) {
        let draft = candidate.draft
        self.init(
            name: draft.name, amount: draft.price.plainText,
            currency: draft.price.currency.rawValue, cycle: draft.cycle.text,
            startDate: draft.startDay.iso, category: candidate.categoryName)
    }
}
