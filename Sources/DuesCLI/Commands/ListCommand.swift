import ArgumentParser
import DuesCLIText
import Foundation

struct ListCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list", abstract: .shown("list.abstract"))

    @Option(help: .copy("list.status")) var status: String?
    @OptionGroup var output: OutputOptions

    func run() throws {
        try output.write(try Service.open().list(status: status)) {
            $0.subscriptions.map(\.line).joined(separator: "\n")
        }
    }
}
