import ArgumentParser
import DuesCore

@main
struct DuesCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "dues",
        abstract: "구독 결제를 조회하고 고칩니다.",
        version: Dues.version
    )
}
