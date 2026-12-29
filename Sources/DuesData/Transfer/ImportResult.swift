import DuesCore
import Foundation

public struct ImportResult: Hashable, Sendable {
    public struct Skipped: Hashable, Sendable {
        /// 건너뛴 까닭. 문구는 화면과 CLI가 만든다.
        public enum Reason: Error, Hashable, Sendable {
            case noName
            case noAmount(name: String)
            case badAmount(name: String, text: String)
            case badCycle(name: String, text: String)
            case badDay(name: String, text: String)
            case badPeople(name: String, text: String)
            case badOrder(name: String)
        }

        /// 원본에서 몇 번째 줄인지. 제목 줄이 1이다.
        public let line: Int
        public let reason: Reason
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
