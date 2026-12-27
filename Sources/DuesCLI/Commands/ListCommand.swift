import ArgumentParser
import DuesData
import Foundation

struct ListCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list", abstract: "구독을 찾습니다.")

    @Option(help: "trial, active, ended, canceled, archived 중 하나.") var status: String?
    @OptionGroup var output: OutputOptions

    func run() throws {
        try output.write(try Service.open().list(status: status)) {
            $0.subscriptions.map(\.line).joined(separator: "\n")
        }
    }
}
