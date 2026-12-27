import DuesCore
import Foundation

/// https://frankfurter.dev 의 v2 API. 키가 필요 없다.
public enum Frankfurter {
    static let base = CurrencyCode.usd
    static let url =
        URL(string: "https://api.frankfurter.dev/v2/rates?base=USD") ?? URL(filePath: "/")

    enum Failure: Error { case badStatus(Int), empty }

    private struct Row: Decodable {
        let quote: String
        let rate: Decimal
    }

    public static let fetch: @Sendable (URL) async throws -> Data = { url in
        let request = URLRequest(url: url, timeoutInterval: 10)
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Failure.badStatus(status) }
        return data
    }

    static func decode(_ data: Data) throws -> [String: Decimal] {
        // 응답에는 세 글자가 아닌 암호화폐 코드도 섞여 있다.
        let rows = try JSONDecoder().decode([Row].self, from: data)
            .filter { CurrencyCode($0.quote) != nil && $0.rate > 0 }
        guard !rows.isEmpty else { throw Failure.empty }
        return Dictionary(rows.map { ($0.quote, $0.rate) }) { _, last in last }
    }
}
