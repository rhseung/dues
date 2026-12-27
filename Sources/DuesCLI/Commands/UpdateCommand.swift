import ArgumentParser
import DuesData
import Foundation

struct UpdateCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "update", abstract: "구독을 고칩니다.",
        discussion: "금액을 바꾸면 오늘부터의 가격으로 기록하고, 지난 결제는 예전 금액으로 남깁니다.")

    @Argument(help: "구독 id.") var id: String
    @Option(.name) var name: String?
    @Option(.amount) var amount: String?
    @Option(.currency) var currency: String?
    @Option(.start) var start: String?
    @OptionGroup var details: DetailOptions
    @OptionGroup var options: WriteOptions

    func run() throws {
        let fields = details.fields(
            name: name, amount: amount, currency: currency, start: start)
        try options.write(
            try Service.open().update(id, fields, dryRun: options.dryRun), "고침")
    }
}
