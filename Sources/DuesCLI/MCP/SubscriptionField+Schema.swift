import MCP

extension SubscriptionField {
    static let schemas = Dictionary(uniqueKeysWithValues: all.map { ($0.jsonName, $0.schema) })

    private var schema: Value {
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
