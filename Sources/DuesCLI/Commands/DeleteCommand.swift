import ArgumentParser
import DuesData
import Foundation

struct DeleteCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete", abstract: "구독과 지출 기록을 영구 삭제합니다.")

    @Argument(help: "구독 id.") var id: String
    @Flag(help: "정말 지웁니다.") var yes = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().delete(id, confirmed: yes, dryRun: options.dryRun), "지움")
    }
}
