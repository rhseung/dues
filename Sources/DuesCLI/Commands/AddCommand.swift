import ArgumentParser
import DuesCLIText
import Foundation

struct AddCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "add", abstract: .shown("add.abstract"))

    @Option(.name) var name: String
    @Option(.amount) var amount: String
    @Option(.currency) var currency: String?
    @Option(.start) var start: String
    @OptionGroup var details: DetailOptions
    @Flag(help: .copy("add.allow-duplicate")) var allowDuplicate = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        let fields = details.fields(
            name: name, amount: amount, currency: currency, start: start)
        try options.write(
            try Service.open().add(fields, allowDuplicate: allowDuplicate, dryRun: options.dryRun),
            .copy("change.added"))
    }
}
