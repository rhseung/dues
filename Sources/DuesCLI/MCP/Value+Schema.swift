import MCP

/// 여러 도구가 함께 받는 인자의 스키마.
extension Value {
    static let subscriptionID: Self = [
        "type": "string", "description": "구독 id. list_subscriptions에서 얻는다",
    ]

    static let dryRun: Self = [
        "type": "boolean", "description": "저장하지 않고 결과만 본다",
    ]
}
