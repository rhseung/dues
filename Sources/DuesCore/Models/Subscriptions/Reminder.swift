import Foundation

public enum Reminder: Hashable, Sendable {
    case standard
    case off
    case daysBefore(Int)
}
