// scripts/gen-registry.sh가 만든 파일. 직접 고치지 않는다.
enum MCPTools {
    static let all: [any MCPTool] = [
        AddSubscription(),
        GetSpendingSummary(),
        GetSubscription(),
        ListSubscriptions(),
        ListUpcomingCharges(),
        SetSubscriptionStatus(),
        UpdateSubscription(),
    ]
}
