import Foundation

/// CLI가 내보내는 문구. 사람이 읽는 출력은 시스템 언어로, JSON과 MCP는 늘 한국어로 나간다.
///
/// 받는 쪽이 정해지는 것은 출력할 때라서 문자열이 아니라 카탈로그의 키로 들고 다닌다.
public struct CLIText: Hashable, Sendable {
    private enum Content: Hashable, Sendable {
        case copy(key: String, arguments: [String])
        case verbatim(String)
        case sentences([CLIText])
    }

    private let content: Content

    public static func copy(_ key: String, _ arguments: String...) -> CLIText {
        .copy(key, arguments)
    }

    public static func copy(_ key: String, _ arguments: [String]) -> CLIText {
        CLIText(content: .copy(key: key, arguments: arguments))
    }

    /// 시스템이나 라이브러리가 준 글처럼 카탈로그에 없는 것.
    public static func verbatim(_ text: String) -> CLIText { CLIText(content: .verbatim(text)) }

    public static func sentences(_ texts: [CLIText]) -> CLIText {
        CLIText(content: .sentences(texts))
    }

    public func string(in language: Language = .system) -> String {
        switch content {
        case .verbatim(let text): text
        case .sentences(let texts):
            texts.map { $0.string(in: language) }.joined(separator: " ")
        case .copy(let key, let arguments):
            String(
                format: language.catalog.localizedString(forKey: key, value: nil, table: nil),
                arguments: arguments)
        }
    }
}

extension CLIText: Encodable {
    /// JSON의 문구는 공개 약속이라 시스템 언어를 따르지 않는다.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(string(in: .contract))
    }
}
