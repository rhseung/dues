import Foundation
import Testing

@testable import DuesData

@Suite struct LogoCacheTests {
    @Test func prefersTouchIconsAndResolvesAddresses() throws {
        let html = """
            <link rel="shortcut icon" href="/favicon.ico">
            <LINK rel='icon' sizes="32x32" href='//cdn.example.com/32.png?a=1&amp;b=2'>
            <link rel="mask-icon" href="/mask.svg">
            <link href=touch.png rel=apple-touch-icon>
            <link rel="stylesheet" href="/icon.css">
            """
        let page = try #require(URL(string: "https://example.com/kr/"))
        #expect(
            LogoCache.iconURLs(in: html, base: page).map(\.absoluteString) == [
                "https://example.com/kr/touch.png", "https://cdn.example.com/32.png?a=1&b=2",
                "https://example.com/favicon.ico",
            ])
    }

    @Test func resolvesAddressesAgainstTheBaseTag() throws {
        let html = """
            <base href="/system/current/en-us/">
            <link rel="apple-touch-icon" href="touch.png">
            """
        let page = try #require(URL(string: "https://example.com/"))
        #expect(
            LogoCache.iconURLs(in: html, base: page).map(\.absoluteString) == [
                "https://example.com/system/current/en-us/touch.png"
            ])
    }

    @Test func keepsTheLogoOnDiskAndSurvivesFailure() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "dues-logos-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let preset = try #require(ServicePreset.all.first { $0.website != nil })
        let pixel = try #require(
            Data(
                base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk"
                    + "+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="))
        let online = LogoCache(directory: directory) { url in
            (url.lastPathComponent == "apple-touch-icon.png" ? pixel : Data("<html>".utf8), url)
        }
        #expect(await online.logo(for: preset) == pixel)

        let offline = LogoCache(directory: directory) { _ in throw URLError(.notConnectedToInternet)
        }
        #expect(await offline.logo(for: preset) == pixel)
        let empty = LogoCache(directory: directory.appending(path: "none")) { _ in
            throw URLError(.notConnectedToInternet)
        }
        #expect(await empty.logo(for: preset) == nil)
    }

    @Test func transparentImagesAreNotLogos() throws {
        let clear = try #require(
            Data(
                base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR42mNg"
                    + "AAIAAAUAAen63NgAAAAASUVORK5CYII="))
        #expect(LogoCache.pixelWidth(of: clear) == nil)
    }
}
