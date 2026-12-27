import MCP

struct GetSubscription: MCPTool {
    let name = "get_subscription"
    let description = "구독 하나의 상세 정보, 가격 기록, 총 지출."
    let order = 2
    let hints: Tool.Annotations = .reading
    let required = ["id"]
    let properties: [String: Value] = ["id": .subscriptionID]

    struct Arguments: Decodable { let id: String }

    func run(_ arguments: Arguments, in service: Service) async throws -> DetailOutput {
        try await service.show(arguments.id)
    }
}
