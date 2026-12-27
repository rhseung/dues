import DuesCore
import Foundation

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
