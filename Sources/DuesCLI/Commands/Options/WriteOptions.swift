import ArgumentParser
import DuesCLIText
import Foundation

struct WriteOptions: ParsableArguments {
    @Flag(help: .copy("option.dry-run")) var dryRun = false
    @OptionGroup var output: OutputOptions

    func write(_ change: ChangeOutput, _ verb: CLIText) throws {
        try output.write(change) {
            "\(($0.saved ? verb : .copy("change.not-saved")).string())\t\($0.subscription.line)"
        }
    }
}
