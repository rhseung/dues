#if os(macOS)
    import Foundation
    import Testing

    @testable import DuesData

    @Suite struct CommandLineLinkTests {
        private let root = temporaryDirectory()
        private let files = FileManager.default

        private func makeLink(app name: String = "Dues.app") throws -> CommandLineLink {
            let app = root.appending(path: name, directoryHint: .isDirectory)
            let link = CommandLineLink(app: app, directory: root.appending(path: "home/.local/bin"))
            try files.createDirectory(
                at: link.tool.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(name.utf8).write(to: link.tool)
            return link
        }

        /// 예전 `make install`이 만들던 모양.
        private func copyOldInstall(to link: CommandLineLink) throws -> URL {
            let resources = link.link.deletingLastPathComponent()
                .appending(path: "Dues_DuesData.bundle")
            try files.createDirectory(at: resources, withIntermediateDirectories: true)
            try Data("old".utf8).write(to: link.link)
            return resources
        }

        @Test func installsAndRemoves() throws {
            let link = try makeLink()
            #expect(link.state == .missing)
            try link.install()
            #expect(link.state == .installed)
            #expect(try String(contentsOf: link.link, encoding: .utf8) == "Dues.app")
            try link.remove()
            #expect(link.state == .missing)
            #expect(files.fileExists(atPath: link.tool.path(percentEncoded: false)))
        }

        @Test func replacesACopiedToolAndItsResources() throws {
            let link = try makeLink()
            let resources = try copyOldInstall(to: link)
            #expect(link.state == .occupied)
            #expect(throws: (any Error).self) { try link.install() }
            try link.remove()
            #expect(try String(contentsOf: link.link, encoding: .utf8) == "old")

            try link.replace()
            #expect(link.state == .installed)
            #expect(!files.fileExists(atPath: resources.path(percentEncoded: false)))
        }

        @Test func seesLinksToAnotherAppAndBrokenLinks() throws {
            let other = try makeLink(app: "Other.app")
            try other.install()
            let link = try makeLink()
            #expect(link.state == .occupied)
            try files.removeItem(at: other.tool)
            #expect(link.state == .occupied)
            try link.replace()
            #expect(link.state == .installed)
        }

        @Test func recognizesItsLinkWhenTheToolCannotBeRead() throws {
            let link = try makeLink()
            try link.install()
            try files.removeItem(at: link.tool)
            #expect(link.state == .installed)
        }

        @Test func failedReplacementKeepsWhatWasThere() throws {
            let link = try makeLink()
            let kept = link.link.appending(path: "file")
            try files.createDirectory(at: link.link, withIntermediateDirectories: true)
            try Data().write(to: kept)
            #expect(throws: POSIXError.self) { try link.replace() }
            let directory = link.link.deletingLastPathComponent().path(percentEncoded: false)
            #expect(try files.contentsOfDirectory(atPath: directory) == ["dues"])
            #expect(files.fileExists(atPath: kept.path(percentEncoded: false)))
        }

        @Test func terminalCommandsDoTheSame() throws {
            let link = try makeLink(app: "Hyunseung's Dues.app")
            try run(link.installCommand)
            #expect(link.state == .installed)
            try run(link.removeCommand)
            #expect(link.state == .missing)

            let resources = try copyOldInstall(to: link)
            try run(link.installCommand)
            #expect(link.state == .installed)
            #expect(!files.fileExists(atPath: resources.path(percentEncoded: false)))
        }

        private func run(_ command: String) throws {
            let process = try Process.run(
                URL(filePath: "/bin/sh"), arguments: ["-c", command])
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
    }
#endif
