import ArgumentParser
import DuesCLIText
import Foundation

struct ShowCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show", abstract: .shown("show.abstract"))

    @Argument(help: .copy("show.id")) var id: String
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().show(id)) { detail in
            var lines = [detail.subscription.line]
            lines.append("\(String.shown("show.monthly"))\t\(detail.monthlyEquivalent.text)")
            lines.append("\(String.shown("show.total"))\t\(detail.totalSpent.text)")
            lines += detail.priceHistory.map {
                "\(String.shown("show.price-since", $0.from))\t\($0.amount) \($0.currency)"
            }
            return lines.joined(separator: "\n")
        }
    }
}
