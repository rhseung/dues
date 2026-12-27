import MCP

struct ListUpcomingCharges: MCPTool {
    let name = "list_upcoming_charges"
    let description = "오늘부터 며칠 안에 결제될 항목과 합계."
    let order = 3
    let hints: Tool.Annotations = .reading
    let properties: [String: Value] = [
        "days": ["type": "integer", "minimum": 0, "maximum": 3660, "description": "기본값 30"]
    ]

    struct Arguments: Decodable { let days: Int? }

    func run(_ arguments: Arguments, in service: Service) async throws -> UpcomingOutput {
        try await service.upcoming(days: arguments.days)
    }
}
