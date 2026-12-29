import Foundation

public enum ImportError: Error, Hashable, Sendable {
    /// 꼭 있어야 하는 열.
    public enum Column: Hashable, Sendable { case name, amount }

    case unreadable
    case recognitionFailed
    case missingColumn(Column)
    case nothingFound
    case newerBackup
}
