#if os(macOS)
    import Foundation

    /// 앱에 든 `dues`를 터미널에서 부를 수 있게 잇는 링크.
    ///
    /// 복사하지 않고 링크를 만든다. 복사본은 앱을 업데이트해도 그대로 남고, 예전 CLI가 새 저장소를 열면
    /// 모르는 필드를 지울 수 있다.
    public struct CommandLineLink: Sendable {
        public enum State: Sendable {
            case missing
            case installed
            /// 다른 앱을 가리키는 링크이거나 따로 설치한 파일.
            case occupied
        }

        public let tool: URL
        public let link: URL

        public init(app: URL, directory: URL = Self.defaultDirectory) {
            tool = app.appending(path: "Contents/Helpers/dues")
            link = directory.appending(path: "dues")
        }

        public static var defaultDirectory: URL {
            .userHomeDirectory.appending(path: ".local/bin", directoryHint: .isDirectory)
        }

        public var state: State {
            // fileExists는 링크를 따라가서, 끊어진 링크를 없는 것으로 본다.
            guard let type = try? FileManager.default.attributesOfItem(atPath: path(link))[.type]
            else { return .missing }
            guard type as? FileAttributeType == .typeSymbolicLink else { return .occupied }
            // 샌드박스에서는 링크를 끝까지 따라가지 못할 수 있어 적힌 경로를 먼저 본다.
            let written = try? FileManager.default.destinationOfSymbolicLink(atPath: path(link))
            if written == path(tool) { return .installed }
            return link.resolvingSymlinksInPath() == tool.resolvingSymlinksInPath()
                ? .installed : .occupied
        }

        /// 이미 다른 것이 있으면 실패한다.
        public func install() throws {
            try createDirectory()
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: tool)
        }

        public func replace() throws {
            try createDirectory()
            let fresh = directory.appending(path: ".dues-\(UUID().uuidString)")
            try FileManager.default.createSymbolicLink(at: fresh, withDestinationURL: tool)
            // 지우고 만들면 중간에 실패했을 때 쓰던 dues까지 사라진다.
            guard rename(path(fresh), path(link)) == 0 else {
                let code = POSIXErrorCode(rawValue: errno) ?? .EIO
                try? FileManager.default.removeItem(at: fresh)
                throw POSIXError(code)
            }
            // 남겨 두면 dues가 앱에 든 서비스 목록과 문구보다 이 예전 것을 먼저 읽는다.
            for resources in leftoverResources
            where FileManager.default.fileExists(atPath: path(resources)) {
                try FileManager.default.removeItem(at: resources)
            }
        }

        /// 이 앱이 만든 링크만 지운다.
        public func remove() throws {
            guard state == .installed else { return }
            try FileManager.default.removeItem(at: link)
        }

        /// 앱이 실패했을 때 터미널에서 대신 실행할 명령.
        public var installCommand: String {
            [
                "mkdir -p \(quoted(directory))",
                "rm -rf \(leftoverResources.map(quoted).joined(separator: " "))",
                "ln -sfn \(quoted(tool)) \(quoted(link))",
            ].joined(separator: " && ")
        }

        public var removeCommand: String { "rm \(quoted(link))" }

        private var directory: URL { link.deletingLastPathComponent() }

        /// 예전 `make install`이 `dues` 옆에 복사한 리소스.
        private var leftoverResources: [URL] {
            ["Dues_DuesData.bundle", "Dues_DuesCLIText.bundle"].map {
                directory.appending(path: $0)
            }
        }

        private func createDirectory() throws {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
        }

        private func path(_ url: URL) -> String {
            let path = url.path(percentEncoded: false)
            return path.hasSuffix("/") ? String(path.dropLast()) : path
        }

        private func quoted(_ url: URL) -> String {
            "'" + path(url).replacing("'", with: #"'\''"#) + "'"
        }
    }
#endif
