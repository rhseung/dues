import MCP

struct GetSpendingSummary: MCPTool {
    let name = "get_spending_summary"
    let description = "한 달의 결제 내역과 합계, 활성 구독의 월 환산 금액."
    let order = 4
    let hints: Tool.Annotations = .reading
    let properties: [String: Value] = [
        "month": ["type": "string", "description": "yyyy-MM. 없으면 이번 달"]
    ]

    struct Arguments: Decodable { let month: String? }

    func run(_ arguments: Arguments, in service: Service) async throws -> SummaryOutput {
        try await service.summary(month: arguments.month)
    }
}
