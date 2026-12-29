import ArgumentParser
import DuesCLIText
import Foundation

struct DeleteCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete", abstract: .shown("delete.abstract"))

    @Argument(help: .copy("option.id")) var id: String
    @Flag(help: .copy("delete.yes")) var yes = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().delete(id, confirmed: yes, dryRun: options.dryRun),
            .copy("change.deleted"))
    }
}
