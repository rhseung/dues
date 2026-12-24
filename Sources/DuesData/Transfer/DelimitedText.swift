import Foundation

/// CSV와 TSV. 따옴표 안의 쉼표와 줄바꿈을 지킨다.
enum DelimitedText {
    static func rows(in text: String) -> [[String]] {
        // Swift는 CRLF를 글자 하나로 본다. 줄 끝을 먼저 하나로 맞춘다.
        let characters = Array(
            text.replacing("\r\n", with: "\n").replacing("\r", with: "\n")
                .drop { $0 == "\u{FEFF}" })
        let separator = separator(in: characters.prefix { $0 != "\n" })
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var isQuoted = false
        var index = 0
        while index < characters.count {
            let character = characters[index]
            index += 1
            if isQuoted {
                if character != "\"" {
                    field.append(character)
                } else if index < characters.count, characters[index] == "\"" {
                    field.append("\"")
                    index += 1
                } else {
                    isQuoted = false
                }
            } else if character == "\"", field.isEmpty {
                isQuoted = true
            } else if character == separator || character == "\n" {
                row.append(field)
                field = ""
                if character == "\n" {
                    rows.append(row)
                    row = []
                }
            } else {
                field.append(character)
            }
        }
        if !field.isEmpty || !row.isEmpty { rows.append(row + [field]) }
        return rows.filter { $0.contains { !$0.trimmed.isEmpty } }
    }

    static func text(from rows: [[String]]) -> String {
        rows.map { $0.map(quoted).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }

    private static func separator(in header: ArraySlice<Character>) -> Character {
        let candidates: [Character] = [",", "\t", ";"]
        return candidates.max { left, right in
            header.count { $0 == left } < header.count { $0 == right }
        } ?? ","
    }

    private static func quoted(_ field: String) -> String {
        guard field.contains(where: { ",\"\n\r".contains($0) }) else { return field }
        return "\"" + field.replacing("\"", with: "\"\"") + "\""
    }

    /// 한국어 Excel은 CSV를 CP949로 저장한다.
    static func decode(_ data: Data) -> String? {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) {
            return String(data: data, encoding: .utf16)
        }
        let korean = CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.dosKorean.rawValue))
        return String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: String.Encoding(rawValue: korean))
    }
}

extension StringProtocol {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
