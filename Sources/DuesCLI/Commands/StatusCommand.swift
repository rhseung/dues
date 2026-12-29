import ArgumentParser
import DuesCLIText
import Foundation

struct StatusCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status", abstract: .shown("status.abstract"))

    @Argument(help: .copy("option.id")) var id: String
    @Argument(help: .copy("status.status")) var status: String
    @Option(help: .copy("status.on")) var on: String?
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().setStatus(id, status, on: on, dryRun: options.dryRun),
            .copy("change.status"))
    }
}
