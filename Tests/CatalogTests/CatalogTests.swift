import Foundation
import Testing

/// 문구가 빠진 채로 화면이나 터미널에 나가는 일을 막는다.
@Suite struct CatalogTests {
    @Test(arguments: Catalog.allCases)
    func everyKeyHasBothLanguages(_ catalog: Catalog) throws {
        for (key, languages) in try catalog.entries() {
            #expect(Set(languages.keys) == ["ko", "en"], "\(key)")
            for values in languages.values {
                #expect(!values.isEmpty && values.allSatisfy { !$0.isEmpty }, "\(key)")
            }
        }
    }

    /// 자리의 수나 종류가 어긋나면 값이 바뀌어 나오거나 실행하다 멈춘다.
    @Test(arguments: Catalog.allCases)
    func bothLanguagesTakeTheSameValues(_ catalog: Catalog) throws {
        for (key, languages) in try catalog.entries() {
            let places = Set(languages.values.joined().map(placeholders))
            #expect(places.count == 1, "\(key): \(places)")
        }
    }

    /// 앱은 키에서 만든 심볼을 쓰므로 없는 키는 빌드가 막는다. 여기서는 쓰지 않는 키를 찾는다.
    @Test func theAppUsesEveryKey() throws {
        let code = try Catalog.app.code()
        let used = Set(code.matches(of: /\.([a-z][A-Za-z0-9]*)/).map { String($0.1) })
        for key in try Catalog.app.entries().keys { #expect(used.contains(symbol(key)), "\(key)") }
    }

    /// CLI는 키를 문자열로 적는다. 옵션의 도움말은 이름에서 키를 만들어 따로 본다.
    @Test func theCLIUsesExactlyTheKeysItHas() throws {
        let code = try Catalog.cli.code()
        let literals = code.matches(of: /"([a-z]+\.[a-z0-9-]+)"/).map { String($0.1) }
        let options = code.matches(of: /static let (\w+)(: Self)? = (Self|\.init)\(/)
            .map { "field." + hyphenated(String($0.1)) }
        #expect(!options.isEmpty)
        let keys = Set(try Catalog.cli.entries().keys)
        #expect(Set(literals + options).symmetricDifference(keys).isEmpty)
    }

    private func placeholders(_ text: String) -> [String] {
        text.matches(of: /%(?:([0-9])\$)?(lld|@)/).enumerated()
            .map { "\($1.output.1.map(String.init) ?? String($0 + 1))\($1.output.2)" }
            .sorted()
    }

    /// Xcode가 키에서 만드는 이름. `import.source.file`은 `importSourceFile`이 된다.
    private func symbol(_ key: String) -> String {
        let words = key.split { ".-".contains($0) }
        return words.prefix(1).joined() + words.dropFirst().map(\.capitalizedFirst).joined()
    }

    private func hyphenated(_ name: String) -> String {
        name.replacing(/[A-Z]/) { "-" + $0.output.lowercased() }
    }
}

extension Substring {
    fileprivate var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
