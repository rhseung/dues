import ArgumentParser
import DuesData
import Foundation

struct UpcomingCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "upcoming", abstract: "다가오는 결제를 봅니다.")

    @Option(help: "오늘부터 며칠 뒤까지 볼지.") var days = 30
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().upcoming(days: days)) {
            ($0.charges.map(\.line) + ["합계\t\($0.total.text)"]).joined(separator: "\n")
        }
    }
}
