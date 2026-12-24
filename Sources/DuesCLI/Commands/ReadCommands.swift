import ArgumentParser
import DuesData
import Foundation

struct OutputOptions: ParsableArguments {
    @Flag(help: "결과를 JSON으로 출력합니다.") var json = false

    func write<Value: Encodable>(_ value: Value, text: (Value) -> String) throws {
        Console.result(
            json ? try Output.text(value) : text(value))
    }
}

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

extension ChargeOutput {
    fileprivate var line: String { "\(date)\t\(name)\t\(amount) \(currency)" }
}
