import MCP

struct ListSubscriptions: MCPTool {
    let name = "list_subscriptions"
    let description = "구독 목록. 상태로 거를 수 있다."
    let order = 1
    let hints: Tool.Annotations = .reading
    let properties: [String: Value] = [
        "status": [
            "type": "string", "enum": ["trial", "active", "ended", "canceled", "archived"],
        ]
    ]

    struct Arguments: Decodable { let status: String? }

    func run(_ arguments: Arguments, in service: Service) async throws -> ListOutput {
        try service.list(status: arguments.status)
    }
}
