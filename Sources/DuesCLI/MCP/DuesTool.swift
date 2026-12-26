import Foundation
import MCP

struct DuesTool: Sendable {
    let definition: Tool
    private let run: @Sendable (Data, Service) async throws -> Data

    func call(_ arguments: [String: Value], _ service: Service) async -> CallTool.Result {
        do {
            try rejectUnknown(arguments)
            let output = try await run(try JSONEncoder().encode(arguments), service)
            return CallTool.Result(
                content: [.text(String(bytes: output, encoding: .utf8) ?? "")],
                structuredContent: try JSONDecoder().decode(Value.self, from: output))
        } catch {
            let failure =
                error is DecodingError
                ? ServiceError.invalid("인자의 형식이 맞지 않습니다.", hint: "도구의 inputSchema를 확인하세요.")
                : ServiceError(error)
            return .error((try? Output.text(["error": failure])) ?? failure.message)
        }
    }

    // 모르는 인자를 조용히 넘기면 이름을 잘못 쓴 수정이 성공한 것처럼 보인다.
    private func rejectUnknown(_ arguments: [String: Value]) throws {
        let known = definition.inputSchema.objectValue?["properties"]?.objectValue ?? [:]
        let unknown = arguments.keys.filter { known[$0] == nil }.sorted()
        guard unknown.isEmpty else {
            throw ServiceError.invalid(
                "모르는 인자입니다: \(unknown.joined(separator: ", "))",
                hint: "쓸 수 있는 인자: \(known.keys.sorted().joined(separator: ", "))")
        }
    }

    private init<Arguments: Decodable & SendableMetatype, Result: Encodable & SendableMetatype>(
        _ name: String, _ description: String, properties: [String: Value] = [:],
        required: [String] = [], hints: Tool.Annotations,
        _ run: @escaping @Sendable (Arguments, Service) async throws -> Result
    ) {
        definition = Tool(
            name: name, description: description,
            inputSchema: [
                "type": "object", "properties": .object(properties),
                "required": .array(required.map { .string($0) }), "additionalProperties": false,
            ],
            annotations: hints)
        self.run = { data, service in
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try Output.json(
                try await run(try decoder.decode(Arguments.self, from: data), service))
        }
    }
}

extension DuesTool {
    static let all = [list, get, upcoming, summary, add, update, setStatus]

    private static let reading: Tool.Annotations = [.readOnly, .idempotent, .closedWorld]

    private struct ListArguments: Decodable { let status: String? }
    private struct IDArguments: Decodable { let id: String }
    private struct UpcomingArguments: Decodable { let days: Int? }
    private struct SummaryArguments: Decodable { let month: String? }

    private struct AddArguments: Decodable {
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

    private struct UpdateArguments: Decodable {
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

    private struct StatusArguments: Decodable {
        let id: String
        let status: String
        let on: String?
        let dryRun: Bool?
    }

    private static let list = DuesTool(
        "list_subscriptions", "구독 목록. 상태로 거를 수 있다.",
        properties: [
            "status": [
                "type": "string", "enum": ["trial", "active", "ended", "canceled", "archived"],
            ]
        ], hints: reading
    ) { (arguments: ListArguments, service) in try service.list(status: arguments.status) }

    private static let get = DuesTool(
        "get_subscription", "구독 하나의 상세 정보, 가격 기록, 총 지출.", properties: ["id": idSchema],
        required: ["id"], hints: reading
    ) { (arguments: IDArguments, service) in try await service.show(arguments.id) }

    private static let upcoming = DuesTool(
        "list_upcoming_charges", "오늘부터 며칠 안에 결제될 항목과 합계.",
        properties: [
            "days": [
                "type": "integer", "minimum": 0, "maximum": 3660, "description": "기본값 30",
            ]
        ], hints: reading
    ) { (arguments: UpcomingArguments, service) in
        try await service.upcoming(days: arguments.days)
    }

    private static let summary = DuesTool(
        "get_spending_summary", "한 달의 결제 내역과 합계, 활성 구독의 월 환산 금액.",
        properties: ["month": ["type": "string", "description": "yyyy-MM. 없으면 이번 달"]],
        hints: reading
    ) { (arguments: SummaryArguments, service) in
        try await service.summary(month: arguments.month)
    }

    private static let add = DuesTool(
        "add_subscription", "구독을 추가한다. 이름과 시작일이 같은 구독이 있으면 conflict 오류가 난다.",
        properties: fieldSchema.merging([
            "allow_duplicate": ["type": "boolean", "description": "같은 구독이 있어도 추가"],
            "dry_run": dryRunSchema,
        ]) { first, _ in first },
        required: SubscriptionField.all.filter(\.isRequired).map(\.jsonName),
        hints: [.nonDestructive, .closedWorld]
    ) { (arguments: AddArguments, service) in
        try service.add(
            arguments.fields, allowDuplicate: arguments.allowDuplicate, dryRun: arguments.dryRun)
    }

    private static let update = DuesTool(
        "update_subscription",
        "구독을 고친다. 보낸 값만 바뀐다. 금액을 바꾸면 오늘부터의 가격으로 기록하고 지난 결제는 그대로 둔다.",
        properties: fieldSchema.merging(["id": idSchema, "dry_run": dryRunSchema]) { first, _ in
            first
        },
        required: ["id"], hints: [.destructive, .idempotent, .closedWorld]
    ) { (arguments: UpdateArguments, service) in
        try service.update(arguments.id, arguments.fields, dryRun: arguments.dryRun)
    }

    private static let setStatus = DuesTool(
        "set_subscription_status", "구독을 해지, 보관하거나 다시 활성으로 돌린다. 지난 지출 기록은 남는다.",
        properties: [
            "id": idSchema,
            "status": ["type": "string", "enum": ["active", "canceled", "archived"]],
            "on": ["type": "string", "description": "해지하거나 보관한 날. yyyy-MM-dd. 없으면 오늘"],
            "dry_run": dryRunSchema,
        ],
        required: ["id", "status"], hints: [.destructive, .idempotent, .closedWorld]
    ) { (arguments: StatusArguments, service) in
        try service.setStatus(
            arguments.id, arguments.status, on: arguments.on, dryRun: arguments.dryRun ?? false)
    }

    private static let idSchema: Value = [
        "type": "string", "description": "구독 id. list_subscriptions에서 얻는다",
    ]

    private static let dryRunSchema: Value = [
        "type": "boolean", "description": "저장하지 않고 결과만 본다",
    ]

    private static let fieldSchema = Dictionary(
        uniqueKeysWithValues: SubscriptionField.all.map { ($0.jsonName, $0.schema) })
}

extension SubscriptionField {
    fileprivate var schema: Value {
        var schema: [String: Value] =
            switch kind {
            case .text: ["type": "string"]
            case .count(let range):
                [
                    "type": "integer", "minimum": .int(range.lowerBound),
                    "maximum": .int(range.upperBound),
                ]
            }
        schema["description"] = description.map { .string($0) }
        return .object(schema)
    }
}
