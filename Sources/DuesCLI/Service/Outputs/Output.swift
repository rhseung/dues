import DuesData
import Foundation

// 여기 있는 이름과 모양은 공개 약속이다. 값이 없는 항목은 JSON에서 빠진다.

enum Output {
    static func text(_ value: some Encodable) throws -> String {
        String(bytes: try json(value), encoding: .utf8) ?? ""
    }

    static func json(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }
}
