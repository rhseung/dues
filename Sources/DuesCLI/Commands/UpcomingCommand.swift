import ArgumentParser
import DuesCLIText
import Foundation

struct UpcomingCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "upcoming", abstract: .shown("upcoming.abstract"))

    @Option(help: .copy("upcoming.days")) var days = 30
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().upcoming(days: days)) {
            ($0.charges.map(\.line) + ["\(String.shown("upcoming.total"))\t\($0.total.text)"])
                .joined(separator: "\n")
        }
    }
}
