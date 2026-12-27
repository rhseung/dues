import Foundation

public enum ImportError: Error, Hashable, Sendable {
    case unreadable
    case recognitionFailed
    case missingColumn(String)
    case nothingFound
    case newerBackup
}
