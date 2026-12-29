import DuesCLIText
import Foundation

/// 결과는 stdout, 나머지는 모두 stderr. `dues mcp`에서는 stdout이 프로토콜 통로다.
enum Console {
    static func result(_ text: String) { write(text, to: .standardOutput) }
    static func info(_ text: String) { write(text, to: .standardError) }

    static func error(_ error: ServiceError, json: Bool) {
        if json, let text = try? Output.text(["error": error]) {
            info(text)
        } else {
            info(.shown("error.label", error.message.string()))
            if let hint = error.hint { info(hint.string()) }
        }
    }

    private static func write(_ text: String, to handle: FileHandle) {
        handle.write(Data((text + "\n").utf8))
    }
}
