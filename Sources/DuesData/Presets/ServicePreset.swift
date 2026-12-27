import DuesCore
import Foundation

public struct ServicePreset: Hashable, Sendable, Identifiable, Decodable {
    public let name: String
    public let aliases: [String]
    public let colorHex: String
    public let categoryName: String
    /// 앱에 담은 단색 로고의 이름. `website`도 있으면 실제 아이콘을 받기 전까지만 쓴다.
    public let glyph: String?
    /// 사이트에 작은 로고밖에 없을 때 대신 그리는, 모양이 같은 SF Symbol.
    public let systemGlyph: String?
    public let glyphColorHex: String?
    public let website: URL?
    /// 사이트의 로고에 바탕이 없을 때 까는 색. 없으면 흰색이다.
    public let logoBackgroundHex: String?
    /// 연간 결제가 기본인 서비스. 나머지는 월간으로 시작한다.
    public let billsYearly: Bool?

    public var id: String { name }

    /// 글자를 비워 두면 화면이 로고를 쓴다.
    public var icon: ServiceIcon { ServiceIcon(symbol: nil, colorHex: colorHex) }

    public var glyphURL: URL? {
        glyph.flatMap { Bundle.module.url(forResource: $0, withExtension: "svg") }
    }

    /// 앞에 있을수록 먼저 보여 준다.
    public static let all: [ServicePreset] = {
        guard let url = Bundle.module.url(forResource: "services", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else { return [] }
        return (try? JSONDecoder().decode([ServicePreset].self, from: data)) ?? []
    }()

    /// 서비스가 있는 카테고리. 기본 카테고리와 순서가 같다.
    public static let categoryNames = Defaults.categories.map(\.name).filter { name in
        all.contains { $0.categoryName == name }
    }

    public static func inCategory(_ name: String?) -> [ServicePreset] {
        guard let name else { return all }
        return all.filter { $0.categoryName == name }
    }

    public static func search(_ text: String) -> [ServicePreset] {
        let query = normalize(text)
        guard !query.isEmpty else { return all }
        let matches = all.compactMap { preset -> (ServicePreset, Int)? in
            let names = ([preset.name] + preset.aliases).map(normalize)
            if names.contains(where: { $0.hasPrefix(query) }) { return (preset, 0) }
            return names.contains { $0.contains(query) } ? (preset, 1) : nil
        }
        return matches.filter { $0.1 == 0 }.map(\.0) + matches.filter { $0.1 == 1 }.map(\.0)
    }

    /// 가져온 이름과 맞는 서비스. `Netflix Premium`처럼 뒤에 요금제가 붙어도 찾는다.
    public static func matching(_ name: String) -> ServicePreset? {
        let target = normalize(name)
        return all.flatMap { preset in
            ([preset.name] + preset.aliases).map { (preset, normalize($0)) }
        }
        .filter { target.hasPrefix($0.1) }
        .max { $0.1.count < $1.1.count }?.0
    }

    /// 직접 고르기 전의 아이콘. 아는 서비스면 로고, 아니면 회색 바탕의 첫 글자로 보인다.
    public static func icon(for name: String) -> ServiceIcon {
        matching(name)?.icon ?? ServiceIcon(symbol: nil, colorHex: nil)
    }

    /// 화면의 강조에 쓰는 색. 로고 바탕이 회색이면 로고 그림의 색을 쓰고, 둘 다 회색이면 바탕색 그대로다.
    var accentHex: String {
        guard !Self.isColorful(colorHex), let glyphColorHex, Self.isColorful(glyphColorHex) else {
            return colorHex
        }
        return glyphColorHex
    }

    private static func isColorful(_ hex: String) -> Bool {
        guard let value = Int(hex, radix: 16) else { return false }
        let parts = [value >> 16 & 0xFF, value >> 8 & 0xFF, value & 0xFF]
        return (parts.max() ?? 0) - (parts.min() ?? 0) > 40
    }

    private static func normalize(_ text: String) -> String {
        text.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil
        )
        .filter { !$0.isWhitespace && $0 != "+" }
    }
}

extension ServiceIcon {
    /// 달력 칸과 상세 화면의 바탕에 쓰는 색.
    ///
    /// 구독에는 로고의 바탕색이 저장되어 있다. 그 색이 서비스의 기본값일 때만 바꿔 보이고, 직접 고른 색은 그대로 둔다.
    /// 서비스 목록에 없을 때 넣은 구독은 색이 비어 있고, 목록에 생기면 그 서비스의 색을 쓴다.
    public func accentHex(for name: String) -> String? {
        guard symbol == nil, image == nil, let preset = ServicePreset.matching(name),
            !hasChosenColor(for: preset)
        else { return colorHex }
        return preset.accentHex
    }

    /// 서비스의 기본색이 아닌 색을 직접 골랐는지.
    public func hasChosenColor(for preset: ServicePreset) -> Bool {
        colorHex != nil && colorHex != preset.colorHex
    }

    /// 로고의 바탕색. 색이 비어 있으면 서비스의 기본색을 쓴다.
    public func backgroundHex(for name: String) -> String? {
        guard symbol == nil, image == nil else { return colorHex }
        return colorHex ?? ServicePreset.matching(name)?.colorHex
    }
}
