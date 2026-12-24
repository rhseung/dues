import Foundation

public struct CurrencyCode: Hashable, Sendable, Comparable {
    public let rawValue: String

    public init?(_ rawValue: String) {
        let code = rawValue.uppercased()
        guard code.count == 3, code.allSatisfy({ $0.isASCII && $0.isLetter }) else { return nil }
        self.rawValue = code
    }

    private init(known code: String) { rawValue = code }

    public static let krw = CurrencyCode(known: "KRW")
    public static let usd = CurrencyCode(known: "USD")
    public static let eur = CurrencyCode(known: "EUR")
    public static let jpy = CurrencyCode(known: "JPY")

    // Locale에 묻지 않고 표로 둔다. 저장된 정수의 뜻이 OS의 지역 데이터에 따라 달라지면 안 된다.
    public var minorUnitDigits: Int {
        switch rawValue {
        case "BIF", "CLP", "DJF", "GNF", "ISK", "JPY", "KMF", "KRW", "PYG", "RWF", "UGX", "VND",
            "VUV", "XAF", "XOF", "XPF":
            0
        case "BHD", "IQD", "JOD", "KWD", "LYD", "OMR", "TND": 3
        default: 2
        }
    }

    public static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}

extension CurrencyCode: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let code = CurrencyCode(text) else {
            throw DecodingError.dataCorruptedError(
                in: container, debugDescription: "통화 코드가 아닙니다: \(text)")
        }
        self = code
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
