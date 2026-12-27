import Foundation

public struct ServiceIcon: Hashable, Sendable {
    /// SF Symbol 이름이나 이모지, 글자 하나. 없으면 이름의 첫 글자를 쓴다.
    public var symbol: String?
    public var colorHex: String?
    /// 직접 고른 그림. 있으면 기호와 로고 대신 쓴다.
    public var image: Data?

    public init(symbol: String?, colorHex: String?, image: Data? = nil) {
        self.symbol = symbol
        self.colorHex = colorHex
        self.image = image
    }
}
