import ArgumentParser
import DuesCLIText
import Foundation

struct UpdateCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "update", abstract: .shown("update.abstract"),
        discussion: .shown("update.discussion"))

    @Argument(help: .copy("option.id")) var id: String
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
            try Service.open().update(id, fields, dryRun: options.dryRun), .copy("change.updated"))
    }
}
