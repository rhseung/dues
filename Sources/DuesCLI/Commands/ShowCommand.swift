import ArgumentParser
import DuesData
import Foundation

struct ShowCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show", abstract: "구독 하나를 자세히 봅니다.")

    @Argument(help: "구독 id. 앞 네 글자 이상만 적어도 됩니다.") var id: String
    @OptionGroup var output: OutputOptions

    func run() async throws {
        try output.write(try await Service.open().show(id)) { detail in
            var lines = [detail.subscription.line]
            lines.append("월 환산\t\(detail.monthlyEquivalent.text)")
            lines.append("총 지출\t\(detail.totalSpent.text)")
            lines += detail.priceHistory.map { "\($0.from)부터\t\($0.amount) \($0.currency)" }
            return lines.joined(separator: "\n")
        }
    }
}
