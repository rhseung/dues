import MCP

struct SetSubscriptionStatus: MCPTool {
    let name = "set_subscription_status"
    let description = "구독을 해지, 보관하거나 다시 활성으로 돌린다. 지난 지출 기록은 남는다."
    let order = 7
    let hints: Tool.Annotations = [.destructive, .idempotent, .closedWorld]
    let required = ["id", "status"]
    let properties: [String: Value] = [
        "id": .subscriptionID,
        "status": ["type": "string", "enum": ["active", "canceled", "archived"]],
        "on": ["type": "string", "description": "해지하거나 보관한 날. yyyy-MM-dd. 없으면 오늘"],
        "dry_run": .dryRun,
    ]

    struct Arguments: Decodable {
        let id: String
        let status: String
        let on: String?
        let dryRun: Bool?
    }

    func run(_ arguments: Arguments, in service: Service) async throws -> ChangeOutput {
        try service.setStatus(
            arguments.id, arguments.status, on: arguments.on, dryRun: arguments.dryRun ?? false)
    }
}
