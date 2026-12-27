import MCP

struct AddSubscription: MCPTool {
    let name = "add_subscription"
    let description = "구독을 추가한다. 이름과 시작일이 같은 구독이 있으면 conflict 오류가 난다."
    let order = 5
    let hints: Tool.Annotations = [.nonDestructive, .closedWorld]
    let required = SubscriptionField.all.filter(\.isRequired).map(\.jsonName)
    let properties = SubscriptionField.schemas.merging([
        "allow_duplicate": ["type": "boolean", "description": "같은 구독이 있어도 추가"],
        "dry_run": .dryRun,
    ]) { first, _ in first }

    struct Arguments: Decodable {
        let fields: SubscriptionFields
        let allowDuplicate: Bool
        let dryRun: Bool

        enum CodingKeys: CodingKey { case allowDuplicate, dryRun }

        init(from decoder: any Decoder) throws {
            fields = try SubscriptionFields(from: decoder)
            let container = try decoder.container(keyedBy: CodingKeys.self)
            allowDuplicate =
                try container.decodeIfPresent(Bool.self, forKey: .allowDuplicate) ?? false
            dryRun = try container.decodeIfPresent(Bool.self, forKey: .dryRun) ?? false
        }
    }

    func run(_ arguments: Arguments, in service: Service) async throws -> ChangeOutput {
        try service.add(
            arguments.fields, allowDuplicate: arguments.allowDuplicate, dryRun: arguments.dryRun)
    }
}
