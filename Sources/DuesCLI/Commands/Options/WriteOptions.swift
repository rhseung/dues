import ArgumentParser
import DuesData
import Foundation

struct WriteOptions: ParsableArguments {
    @Flag(help: "저장하지 않고 결과만 봅니다.") var dryRun = false
    @OptionGroup var output: OutputOptions

    func write(_ change: ChangeOutput, _ verb: String) throws {
        try output.write(change) {
            ($0.saved ? verb : "저장하지 않음") + "\t" + $0.subscription.line
        }
    }
}
