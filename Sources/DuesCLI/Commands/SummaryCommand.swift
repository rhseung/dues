import ArgumentParser
import DuesCLIText
import Foundation

struct SummaryCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "summary", abstract: .shown("summary.abstract"))

    @Option(help: .copy("summary.month")) var month: String?
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().summary(month: month)) {
            ($0.charges.map(\.line) + [
                "\(String.shown("summary.total", $0.month))\t\($0.total.text)",
                "\(String.shown("show.monthly"))\t\($0.monthlyEquivalent.text)",
            ]).joined(separator: "\n")
        }
    }
}
