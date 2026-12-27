import Foundation

extension URL {
    /// 사람이 적은 웹 주소. `https://`는 빼고 적어도 된다.
    public init?(webAddress text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text.contains("://") ? text : "https://" + text),
            ["http", "https"].contains(url.scheme?.lowercased()),
            url.host()?.contains(".") == true
        else { return nil }
        self = url
    }
}
