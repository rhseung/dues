import CoreData
import Foundation
import SwiftData

public struct SyncEvent: Hashable, Sendable {
    public let finishedAt: Date
    public let failure: String?
}
