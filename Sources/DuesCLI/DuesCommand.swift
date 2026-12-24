import ArgumentParser
import DuesCore
import Foundation

@main
struct DuesCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "dues",
        abstract: "구독 결제를 조회하고 고칩니다.",
        version: Dues.version,
        subcommands: [
            ListCommand.self, ShowCommand.self, UpcomingCommand.self, SummaryCommand.self,
            AddCommand.self, UpdateCommand.self, StatusCommand.self, DeleteCommand.self,
            ImportCommand.self,
            MCPCommand.self,
        ]
    )

    static func main() async {
        let arguments = Array(CommandLine.arguments.dropFirst())
        do {
            var command = try parseAsRoot(arguments)
            if var command = command as? any AsyncParsableCommand {
                try await command.run()
            } else {
                try command.run()
            }
        } catch {
            finish(error, json: arguments.contains("--json"))
        }
    }

    private static func finish(_ error: any Error, json: Bool) -> Never {
        let code = exitCode(for: error)
        // 도움말과 버전도 오류로 전달된다.
        if code == .success || error is ExitCode { exit(withError: error) }
        if code == .validationFailure {
            guard json else { exit(withError: error) }
            let failure = ServiceError.invalid(message(for: error), hint: "dues --help를 보세요.")
            Console.error(failure, json: true)
            Foundation.exit(failure.code.exitCode)
        }
        let failure = ServiceError(error)
        Console.error(failure, json: json)
        Foundation.exit(failure.code.exitCode)
    }
}
