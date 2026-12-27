import Foundation

/// 저장소 전체를 담는 JSON 파일. 예전 백업을 계속 읽어야 하므로 필드는 추가만 한다.
public enum Backup {
    static let version = 1

    public static func data(_ library: Library, now: Date) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(BackupFile(library, now: now))
    }

    public static func library(from data: Data) throws -> Library {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        struct Header: Decodable { let version: Int }
        guard let header = try? decoder.decode(Header.self, from: data) else {
            throw ImportError.unreadable
        }
        guard header.version <= version else { throw ImportError.newerBackup }
        do {
            return try decoder.decode(BackupFile.self, from: data).library
        } catch {
            throw ImportError.unreadable
        }
    }

    /// iCloud Drive의 Dues 폴더. iCloud Drive를 끈 Mac이면 `nil`.
    public static var iCloudDriveDirectory: URL? {
        let drive = URL.userLibraryDirectory.appending(
            path: "Mobile Documents/com~apple~CloudDocs")
        guard FileManager.default.fileExists(atPath: drive.path(percentEncoded: false)) else {
            return nil
        }
        return drive.appending(path: "Dues", directoryHint: .isDirectory)
    }

    /// 파일 이름에 Mac을 구분하는 값을 넣는다. 두 Mac이 한 파일을 쓰면 서로의 백업을 덮어쓴다.
    /// 비어 있는 저장소로는 덮어쓰지 않는다. 데이터를 지운 직후가 백업이 가장 필요한 때다.
    @discardableResult
    public static func write(
        _ library: Library, to directory: URL, device: String, now: Date = .now
    ) throws -> Bool {
        guard !library.subscriptions.isEmpty else { return false }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let safe = device.map { $0.isLetter || $0.isNumber ? $0 : "-" }
        let file = directory.appending(path: "Dues-\(String(safe)).json")
        try data(library, now: now).write(to: file, options: .atomic)
        return true
    }
}
