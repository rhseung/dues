import ArgumentParser
import DuesData
import Foundation

struct AddCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "add", abstract: "구독을 추가합니다.")

    @Option(.name) var name: String
    @Option(.amount) var amount: String
    @Option(.currency) var currency: String?
    @Option(.start) var start: String
    @OptionGroup var details: DetailOptions
    @Flag(help: "이름과 시작일이 같은 구독이 있어도 추가합니다.") var allowDuplicate = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        let fields = details.fields(
            name: name, amount: amount, currency: currency, start: start)
        try options.write(
            try Service.open().add(fields, allowDuplicate: allowDuplicate, dryRun: options.dryRun),
            "추가함")
    }
}
