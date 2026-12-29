import DuesCLIText
import Foundation
import MCP

/// MCP 도구 하나. `Tools`에 `struct 이름: MCPTool`로 파일을 넣고 `make generate`를 돌리면 등록된다.
protocol MCPTool: Sendable {
    associatedtype Arguments: Decodable & SendableMetatype
    associatedtype Reply: Encodable & SendableMetatype

    var name: String { get }
    var description: String { get }
    /// 도구 목록에서의 자리. 작은 것이 먼저 온다.
    var order: Int { get }
    var properties: [String: Value] { get }
    var required: [String] { get }
    var hints: Tool.Annotations { get }

    func run(_ arguments: Arguments, in service: Service) async throws -> Reply
}

extension MCPTool {
    var required: [String] { [] }

    var definition: Tool {
        Tool(
            name: name, description: description,
            inputSchema: [
                "type": "object", "properties": .object(properties),
                "required": .array(required.map { .string($0) }), "additionalProperties": false,
            ],
            annotations: hints)
    }

    func call(_ arguments: [String: Value], in service: Service) async -> CallTool.Result {
        do {
            try rejectUnknown(arguments)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let decoded = try decoder.decode(
                Arguments.self, from: try JSONEncoder().encode(arguments))
            let output = try Output.json(try await run(decoded, in: service))
            return CallTool.Result(
                content: [.text(String(bytes: output, encoding: .utf8) ?? "")],
                structuredContent: try JSONDecoder().decode(Value.self, from: output))
        } catch {
            let failure =
                error is DecodingError
                ? ServiceError.invalid(
                    .copy("error.arguments"), hint: .copy("error.arguments-hint"))
                : ServiceError(error)
            return .error(
                (try? Output.text(["error": failure])) ?? failure.message.string(in: .contract))
        }
    }

    // 모르는 인자를 조용히 넘기면 이름을 잘못 쓴 수정이 성공한 것처럼 보인다.
    private func rejectUnknown(_ arguments: [String: Value]) throws {
        let known = properties
        let unknown = arguments.keys.filter { known[$0] == nil }.sorted()
        guard unknown.isEmpty else {
            throw ServiceError.invalid(
                .copy("error.unknown-arguments", unknown.joined(separator: ", ")),
                hint: .copy(
                    "error.unknown-arguments-hint", known.keys.sorted().joined(separator: ", ")))
        }
    }
}
