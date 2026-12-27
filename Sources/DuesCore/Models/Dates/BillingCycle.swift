import Foundation

public enum BillingCycle: Hashable, Sendable {
    case once
    case every(Int, Unit)

    public enum Unit: String, CaseIterable, Sendable, Codable {
        case day, week, month, year
    }

    public static let monthly = BillingCycle.every(1, .month)
    public static let yearly = BillingCycle.every(1, .year)

    public static let allowedCounts = 1...999

    /// `once`, `1month`, `2week`.
    public init?(text: String) {
        if text == "once" {
            self = .once
            return
        }
        guard let match = text.wholeMatch(of: /([0-9]{1,3})(day|week|month|year)s?/),
            let count = Int(match.1), Self.allowedCounts.contains(count),
            let unit = Unit(rawValue: String(match.2))
        else { return nil }
        self = .every(count, unit)
    }

    public var text: String {
        switch self {
        case .once: "once"
        case .every(let count, let unit): "\(count)\(unit.rawValue)"
        }
    }

    /// 한 달에 결제되는 평균 횟수. 한 번만 내는 결제는 월 환산에 넣지 않는다.
    var chargesPerMonth: Decimal {
        // 그레고리력 400년은 146,097일이고 4,800개월이다.
        let daysPerMonth = Decimal(146_097) / 4_800
        switch self {
        case .once: return 0
        case .every(let count, .day): return daysPerMonth / Decimal(count)
        case .every(let count, .week): return daysPerMonth / Decimal(count * 7)
        case .every(let count, .month): return 1 / Decimal(count)
        case .every(let count, .year): return 1 / Decimal(count * 12)
        }
    }
}

extension BillingCycle: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let cycle = BillingCycle(text: text) else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "결제 주기가 아닙니다: \(text)")
        }
        self = cycle
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}
