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
