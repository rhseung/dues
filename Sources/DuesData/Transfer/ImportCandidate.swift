import Foundation

/// 가져오기 전에 사용자에게 보여 줄 구독 하나.
public struct ImportCandidate: Hashable, Sendable, Identifiable {
    public let id = UUID()
    public var draft: SubscriptionDraft
    public var status = Subscription.Status.active
    // 가져올 때 없는 이름은 새로 만든다.
    public var listName: String?
    public var categoryName: String?
    public var paymentMethodName: String?
    /// 원본에 결제일이 없어 오늘로 채웠다.
    public var assumesToday = false
    /// 원본에서 금액을 찾지 못했다. 사용자가 적어야 가져올 수 있다.
    public var needsPrice = false
    /// 이름이 같은 구독이 이미 있다.
    public var isExisting = false

    public init(draft: SubscriptionDraft) { self.draft = draft }
}

public struct ImportResult: Hashable, Sendable {
    public struct Skipped: Hashable, Sendable {
        /// 원본에서 몇 번째 줄인지. 제목 줄이 1이다.
        public let line: Int
        public let reason: String
    }

    public var candidates: [ImportCandidate] = []
    public var skipped: [Skipped] = []

    public init(candidates: [ImportCandidate] = []) { self.candidates = candidates }

    mutating func markExisting(in library: Library) {
        let names = Set(library.subscriptions.map { $0.name.lowercased() })
        for index in candidates.indices {
            candidates[index].isExisting = names.contains(
                candidates[index].draft.name.trimmed.lowercased())
        }
    }
}

public enum ImportError: Error, Hashable, Sendable {
    case unreadable
    case recognitionFailed
    case missingColumn(String)
    case nothingFound
    case newerBackup
}
