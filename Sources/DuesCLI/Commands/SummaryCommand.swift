import ArgumentParser
import DuesData
import Foundation

struct SummaryCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "summary", abstract: "한 달의 결제와 합계를 봅니다.")

    @Option(help: "yyyy-MM. 없으면 이번 달.") var month: String?
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().summary(month: month)) {
            ($0.charges.map(\.line) + [
                "\($0.month) 합계\t\($0.total.text)", "월 환산\t\($0.monthlyEquivalent.text)",
            ]).joined(separator: "\n")
        }
    }
}
