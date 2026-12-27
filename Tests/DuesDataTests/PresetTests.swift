import DuesCore
import DuesData
import Foundation
import Testing

@Suite struct PresetTests {
    @Test func bundledServicesAreValid() {
        let all = ServicePreset.all
        #expect(all.count > 40)
        #expect(Set(all.map(\.name)).count == all.count)
        let categories = Set(Defaults.categories.map(\.name))
        for preset in all {
            #expect(categories.contains(preset.categoryName), "\(preset.name)")
            #expect(preset.colorHex.wholeMatch(of: /[0-9A-F]{6}/) != nil, "\(preset.name)")
            // 단색 로고는 하나만 담고, 없으면 사이트가 있어야 한다.
            #expect(preset.glyph == nil || preset.glyphURL != nil, "\(preset.name)")
            #expect(preset.glyph == nil || preset.systemGlyph == nil, "\(preset.name)")
            #expect(
                preset.glyph != nil || preset.systemGlyph != nil || preset.website != nil,
                "\(preset.name)")
        }
    }

    @Test func searchFindsKoreanNames() {
        #expect(ServicePreset.search("넷플").first?.name == "Netflix")
        #expect(ServicePreset.search("spot").first?.name == "Spotify")
        #expect(ServicePreset.search("카카오톡").map(\.name) == ["톡클라우드", "이모티콘 플러스"])
        #expect(ServicePreset.search("애드가드").map(\.name) == ["AdGuard"])
        #expect(ServicePreset.search("노타빌리티").map(\.name) == ["Notability"])
        #expect(ServicePreset.search("없는 서비스").isEmpty)
    }

    @Test func categoriesCoverEveryServiceOnce() {
        let grouped = ServicePreset.categoryNames.flatMap(ServicePreset.inCategory)
        #expect(grouped.count == ServicePreset.all.count)
        #expect(Set(grouped) == Set(ServicePreset.all))
        #expect(ServicePreset.inCategory(nil) == ServicePreset.all)
        #expect(ServicePreset.inCategory("음악").map(\.name).contains("Spotify"))
    }

    @Test func appleDeveloperIsYearlyAndDistinctFromAppleOne() {
        #expect(ServicePreset.search("애플 개발자").map(\.name) == ["Apple Developer"])
        #expect(ServicePreset.matching("Apple Developer Program")?.billsYearly == true)
        #expect(ServicePreset.matching("Apple One")?.billsYearly == nil)
    }

    @Test func importedNamesMatchTheLongestService() {
        #expect(ServicePreset.matching("Apple Music Family")?.name == "Apple Music")
        #expect(ServicePreset.matching("iCloud+ 200GB")?.name == "iCloud+")
        #expect(ServicePreset.matching("톡서랍 플러스")?.name == "톡클라우드")
        #expect(ServicePreset.matching("동네 헬스장") == nil)
    }

    @Test func everyGoogleAIPlanHasALogo() {
        #expect(ServicePreset.matching("Google AI Plus")?.name == "Google AI Plus")
        #expect(ServicePreset.matching("Google AI Pro")?.name == "Google AI Pro")
        #expect(ServicePreset.matching("Google AI Ultra")?.website != nil)
        #expect(ServicePreset.search("google ai").map(\.name).contains("Google AI Plus"))
    }

    /// 서비스 목록에 없을 때 넣은 구독에는 색이 없다.
    @Test func subscriptionsAddedBeforeTheServiceGetItsColors() {
        let empty = ServiceIcon(symbol: nil, colorHex: nil)
        #expect(empty.accentHex(for: "Google AI Plus") == "4285F4")
        #expect(empty.accentHex(for: "Netflix") == "E50914")
        #expect(empty.backgroundHex(for: "Netflix") == "1A1A1A")
        #expect(empty.backgroundHex(for: "동네 헬스장") == nil)
        #expect(ServiceIcon(symbol: "🍿", colorHex: nil).backgroundHex(for: "Netflix") == nil)
        #expect(
            ServiceIcon(symbol: nil, colorHex: "8E8E93").backgroundHex(for: "Netflix") == "8E8E93")
    }

    @Test func onlyAChosenColorKeepsTheBundledLogo() throws {
        let icloud = try #require(ServicePreset.matching("iCloud+ 200GB"))
        #expect(icloud.website != nil && icloud.glyphURL != nil)
        #expect(!icloud.icon.hasChosenColor(for: icloud))
        #expect(!ServiceIcon(symbol: nil, colorHex: nil).hasChosenColor(for: icloud))
        #expect(ServiceIcon(symbol: nil, colorHex: "FF5E57").hasChosenColor(for: icloud))
    }

    @Test func accentUsesTheLogoColorWhenItsBackgroundIsGray() {
        func accent(_ name: String) -> String? {
            ServicePreset.icon(for: name).accentHex(for: name)
        }
        #expect(accent("Netflix Premium") == "E50914")
        #expect(accent("Spotify") == "1ED760")
        #expect(accent("GitHub") == ServicePreset.matching("GitHub")?.colorHex)
        #expect(accent("동네 헬스장") == nil)
    }

    @Test func accentKeepsWhatThePersonChose() {
        let background = ServicePreset.icon(for: "Netflix").colorHex
        #expect(
            ServiceIcon(symbol: nil, colorHex: "0A84FF").accentHex(for: "Netflix") == "0A84FF")
        #expect(
            ServiceIcon(symbol: "🍿", colorHex: background).accentHex(for: "Netflix") == background)
        #expect(
            ServiceIcon(symbol: nil, colorHex: background, image: Data([1]))
                .accentHex(for: "Netflix") == background)
    }

    @Test func resettingAnIconBringsBackTheServiceColor() {
        let netflix = ServicePreset.matching("Netflix")
        #expect(ServicePreset.icon(for: "Netflix Premium") == netflix?.icon)
        #expect(ServicePreset.icon(for: "Netflix").colorHex == netflix?.colorHex)
        #expect(
            ServicePreset.icon(for: "동네 헬스장") == ServiceIcon(symbol: nil, colorHex: nil))
    }
}
