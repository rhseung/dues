import DuesCore

/// 다가오는 결제 하나.
public struct Upcoming: Identifiable {
    public let charge: Charge
    public let subscription: Subscription

    public var id: String { "\(charge.subscriptionID)\(charge.day.iso)" }
    public var endsTrial: Bool { charge.day == subscription.trialEndDay }
}
