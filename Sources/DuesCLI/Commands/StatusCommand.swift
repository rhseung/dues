import ArgumentParser
import DuesData
import Foundation

struct StatusCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status", abstract: "구독을 해지, 보관하거나 다시 활성으로 돌립니다.")

    @Argument(help: "구독 id.") var id: String
    @Argument(help: "active, canceled, archived 중 하나.") var status: String
    @Option(help: "해지하거나 보관한 날. 없으면 오늘.") var on: String?
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().setStatus(id, status, on: on, dryRun: options.dryRun), "바꿈")
    }
}
