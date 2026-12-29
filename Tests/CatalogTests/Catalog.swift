import Foundation
import Testing

/// 저장소에 있는 문구 카탈로그 하나와 그 문구를 쓰는 코드.
enum Catalog: String, CaseIterable, Sendable {
    case app = "App/Shared"
    case cli = "Sources/DuesCLIText"

    private static let root = URL(filePath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()

    /// 이 카탈로그를 읽는 코드가 있는 폴더.
    private var source: String {
        switch self {
        case .app: "App"
        case .cli: "Sources/DuesCLI"
        }
    }

    /// 키와 언어마다의 값. 복수형이면 값이 여럿이다.
    func entries() throws -> [String: [String: [String]]] {
        let file = Self.root.appending(path: "\(rawValue)/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
        let strings = try #require((json as? [String: Any])?["strings"] as? [String: Any])
        return strings.mapValues { entry in
            let localizations = (entry as? [String: Any])?["localizations"] as? [String: Any]
            return (localizations ?? [:]).mapValues(Self.values)
        }
    }

    func code() throws -> String {
        let folder = Self.root.appending(path: source)
        let files = try #require(
            FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil))
        return try files.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" }
            .map { try String(contentsOf: $0, encoding: .utf8) }
            .joined(separator: "\n")
    }

    private static func values(_ node: Any) -> [String] {
        guard let node = node as? [String: Any] else { return [] }
        if let value = node["value"] as? String { return [value] }
        return node.values.flatMap(values)
    }
}
