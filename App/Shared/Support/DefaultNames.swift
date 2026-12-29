import SwiftUI

/// 처음부터 들어 있는 카테고리와 목록의 이름. 저장소에는 한국어 이름을 두고 보일 때만 옮긴다.
enum DefaultNames {
    private static let resources: [String: LocalizedStringResource] = [
        "개인": .defaultPersonal, "업무": .defaultWork, "엔터테인먼트": .defaultEntertainment,
        "음악": .defaultMusic, "AI": .defaultAi, "생산성": .defaultProductivity,
        "유틸리티": .defaultUtilities, "학습": .defaultEducation, "기타": .defaultOther,
    ]

    /// 사용자가 지은 이름은 그대로 둔다.
    static func shown(_ name: String) -> String {
        resources[name].map { String(localized: $0) } ?? name
    }

    /// 칸을 건드리기만 했을 때 옮긴 이름이 저장되지 않게 한다.
    static func binding(_ name: Binding<String>) -> Binding<String> {
        Binding(
            get: { shown(name.wrappedValue) },
            set: { if $0 != shown(name.wrappedValue) { name.wrappedValue = $0 } })
    }
}
