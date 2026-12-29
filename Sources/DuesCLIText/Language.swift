import Foundation

public enum Language: String, CaseIterable, Sendable {
    case korean = "ko"
    case english = "en"

    /// JSON과 MCP에 쓰는 언어.
    public static let contract = Language.korean

    /// `DUES_LANGUAGE`는 시스템 설정과 다른 언어로 볼 때 쓴다.
    public static let system: Language = {
        if let chosen = ProcessInfo.processInfo.environment["DUES_LANGUAGE"].flatMap(Self.init) {
            return chosen
        }
        let best = Bundle.preferredLocalizations(
            from: allCases.map(\.rawValue), forPreferences: Locale.preferredLanguages)
        return best.first.flatMap(Self.init) ?? .korean
    }()

    /// 시스템 언어와 상관없이 이 언어의 문구만 읽는다.
    var catalog: Bundle {
        Bundle.module.path(forResource: rawValue, ofType: "lproj").flatMap(Bundle.init(path:))
            ?? .module
    }
}
