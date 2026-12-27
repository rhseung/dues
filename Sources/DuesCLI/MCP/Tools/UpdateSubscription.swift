import MCP

struct UpdateSubscription: MCPTool {
    let name = "update_subscription"
    let description =
        "구독을 고친다. 보낸 값만 바뀐다. 금액을 바꾸면 오늘부터의 가격으로 기록하고 지난 결제는 그대로 둔다."
    let order = 6
    let hints: Tool.Annotations = [.destructive, .idempotent, .closedWorld]
    let required = ["id"]
    let properties = SubscriptionField.schemas.merging([
        "id": .subscriptionID, "dry_run": .dryRun,
    ]) { first, _ in first }

    struct Arguments: Decodable {
        let id: String
        let fields: SubscriptionFields
        let dryRun: Bool

        enum CodingKeys: CodingKey { case id, dryRun }

        init(from decoder: any Decoder) throws {
            fields = try SubscriptionFields(from: decoder)
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(String.self, forKey: .id)
            dryRun = try container.decodeIfPresent(Bool.self, forKey: .dryRun) ?? false
        }
    }

    func run(_ arguments: Arguments, in service: Service) async throws -> ChangeOutput {
        try service.update(arguments.id, arguments.fields, dryRun: arguments.dryRun)
    }
}
