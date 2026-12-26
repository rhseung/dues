import Foundation
import ImageIO

/// 서비스가 자기 사이트에 올려 둔 아이콘을 받아 이 Mac에만 저장한다.
/// 공개 저장소에 로고 파일을 담지 않으려고 실행할 때 받는다. `docs/decisions/0004-service-logos.md`
public actor LogoCache {
    public typealias Fetch = @Sendable (URL) async throws -> (data: Data, finalURL: URL)

    private let directory: URL
    private let fetch: Fetch
    private var running: [String: Task<Data?, Never>] = [:]

    public static var defaultDirectory: URL {
        URL.cachesDirectory.appending(path: "me.rhseung.dues/Logos", directoryHint: .isDirectory)
    }

    public init(directory: URL = defaultDirectory, fetch: @escaping Fetch = LogoCache.download) {
        self.directory = directory
        self.fetch = fetch
    }

    /// 받은 결과는 실패까지 기억해 앱을 켜 둔 동안 같은 사이트에 다시 묻지 않는다.
    public func logo(for preset: ServicePreset) async -> Data? {
        guard let website = preset.website, let host = website.host() else { return nil }
        if let task = running[host] { return await task.value }
        let file = directory.appending(path: host)
        let task = Task { [fetch, directory] () -> Data? in
            let saved = try? Data(contentsOf: file)
            if let saved, Self.isFresh(file) { return saved }
            guard let data = await Self.best(from: website, fetch: fetch) else { return saved }
            try? FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
            return data
        }
        running[host] = task
        return await task.value
    }

    private static func isFresh(_ file: URL) -> Bool {
        let values = try? file.resourceValues(forKeys: [.contentModificationDateKey])
        guard let date = values?.contentModificationDate else { return false }
        return Date.now.timeIntervalSince(date) < 30 * 24 * 3600
    }

    private static func best(from website: URL, fetch: Fetch) async -> Data? {
        var candidates: [URL] = []
        if let page = try? await fetch(website) {
            let html = String(bytes: page.data, encoding: .utf8) ?? ""
            candidates = iconURLs(in: html, base: page.finalURL)
        }
        for path in ["/apple-touch-icon.png", "/favicon.ico"] {
            if let url = URL(string: path, relativeTo: website)?.absoluteURL,
                !candidates.contains(url)
            {
                candidates.append(url)
            }
        }
        var best: (data: Data, width: Int)?
        for url in candidates.prefix(6) {
            guard let data = try? await fetch(url).data, let width = pixelWidth(of: data) else {
                continue
            }
            if width > best?.width ?? 0 { best = (data, width) }
            if width >= 120 { break }
        }
        return best?.data
    }

    static func iconURLs(in html: String, base: URL) -> [URL] {
        // icloud.com은 <base>를 기준으로 아이콘 주소를 적는다.
        let baseHref = html.firstMatch(of: /<base\b[^>]*>/.ignoresCase())
            .flatMap { attribute("href", in: String($0.output)) }
        let base = baseHref.flatMap { URL(string: $0, relativeTo: base)?.absoluteURL } ?? base
        var found: [(score: Int, url: URL)] = []
        for match in html.matches(of: /<link\b[^>]*>/.ignoresCase()) {
            let tag = String(match.output)
            guard let rel = attribute("rel", in: tag)?.lowercased(), rel.contains("icon"),
                !rel.contains("mask"), let href = attribute("href", in: tag),
                let url = URL(
                    string: href.replacing("&amp;", with: "&"), relativeTo: base)?.absoluteURL,
                url.scheme == "https", !found.contains(where: { $0.url == url })
            else { continue }
            let size = attribute("sizes", in: tag)?.prefix { $0.isNumber }
            let isTouchIcon = rel.contains("apple")
            found.append(((size.flatMap { Int($0) } ?? 0) + (isTouchIcon ? 1000 : 0), url))
        }
        return found.sorted { $0.score > $1.score }.map(\.url)
    }

    private static func attribute(_ name: String, in tag: String) -> String? {
        let pattern = "\\b\(name)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))"
        guard let regex = try? Regex(pattern).ignoresCase(),
            let match = tag.firstMatch(of: regex)
        else { return nil }
        return (1...3).lazy.compactMap { match.output[$0].substring }.first.map(String.init)
    }

    /// 그림이 있는 이미지의 너비. macOS는 색상표를 쓰는 옛 ICO를 투명한 그림으로 읽어서
    /// 크기만 믿으면 빈 로고가 저장된다.
    static func pixelWidth(of data: Data) -> Int? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return (0..<CGImageSourceGetCount(source)).compactMap { index in
            CGImageSourceCreateImageAtIndex(source, index, nil)
        }
        .filter(hasVisiblePixels).map(\.width).max()
    }

    private static func hasVisiblePixels(_ image: CGImage) -> Bool {
        let side = 16
        var alpha = [UInt8](repeating: 0, count: side * side)
        return alpha.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8,
                    bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return buffer.contains { $0 > 32 }
        }
    }

    public static func download(_ url: URL) async throws -> (data: Data, finalURL: URL) {
        var request = URLRequest(url: url, timeoutInterval: 10)
        // 브라우저가 아니면 아이콘 주소가 빠진 페이지를 주는 곳이 있다.
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15"
                + " (KHTML, like Gecko) Version/18.0 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return (data, response.url ?? url)
    }
}
