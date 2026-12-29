import ArgumentParser
import DuesCLIText
import Foundation

struct OutputOptions: ParsableArguments {
    @Flag(help: .copy("option.json")) var json = false

    func write<Value: Encodable>(_ value: Value, text: (Value) -> String) throws {
        Console.result(
            json ? try Output.text(value) : text(value))
    }
}
