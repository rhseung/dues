import DuesCore
import Foundation

/// 앱과 CLI가 함께 쓰고 기기 사이에 동기화하는 설정. 기기마다 다른 설정은 앱이 따로 저장한다.
public struct Preferences: Hashable, Sendable {
    public var baseCurrency: CurrencyCode = .krw
    public var favoriteCurrencies: [CurrencyCode] = [.usd, .jpy]

    public init() {}

    init(stored: [String: String]) {
        if let code = stored["baseCurrency"].flatMap(CurrencyCode.init) { baseCurrency = code }
        if let text = stored["favoriteCurrencies"] {
            favoriteCurrencies = text.split(separator: ",").compactMap { CurrencyCode(String($0)) }
        }
    }

    var stored: [String: String] {
        [
            "baseCurrency": baseCurrency.rawValue,
            "favoriteCurrencies": favoriteCurrencies.map(\.rawValue).joined(separator: ","),
        ]
    }
}
