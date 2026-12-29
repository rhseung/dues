import Foundation
import Testing

/// 빌드된 `dues`를 임시 저장소에서 실행한다. 오늘은 2026-12-25로 고정한다.
struct Sandbox {
    let directory = URL.temporaryDirectory.appending(path: "dues-cli-tests/\(UUID().uuidString)")

    private final class Marker {}
    private static let executable = Bundle(for: Marker.self).bundleURL
        .deletingLastPathComponent().appending(path: "dues")

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // 받은 시각이 DUES_NOW와 같아 네트워크로 나가지 않는다.
        let fetchedAt = Self.now.timeIntervalSinceReferenceDate
        let rates = #"{"base":"USD","rates":{"KRW":1400,"JPY":150},"fetchedAt":\#(fetchedAt)}"#
        try Data(rates.utf8).write(to: directory.appending(path: "rates.json"))
    }

    static let now = Date(timeIntervalSince1970: 1_798_167_600)  // 2026-12-25T03:00:00Z

    struct Output {
        let status: Int32
        let stdout: String
        let stderr: String

        func json() throws -> [String: Any] {
            let value = try JSONSerialization.jsonObject(with: Data(stdout.utf8))
            return try #require(value as? [String: Any])
        }
    }

    func process(_ arguments: [String], language: String = "ko") -> Process {
        let process = Process()
        process.executableURL = Self.executable
        process.arguments = arguments
        process.environment = [
            "DUES_DATA_DIR": directory.path(percentEncoded: false),
            "DUES_NOW": Self.now.ISO8601Format(), "TZ": "Asia/Seoul",
            "DUES_LANGUAGE": language,
        ]
        return process
    }

    func run(
        _ arguments: String..., input: String = "", language: String = "ko"
    ) throws -> Output {
        let process = process(arguments, language: language)
        let stdin = directory.appending(path: UUID().uuidString)
        let stdout = directory.appending(path: UUID().uuidString)
        let stderr = directory.appending(path: UUID().uuidString)
        try Data(input.utf8).write(to: stdin)
        for file in [stdout, stderr] { try Data().write(to: file) }
        process.standardInput = try FileHandle(forReadingFrom: stdin)
        process.standardOutput = try FileHandle(forWritingTo: stdout)
        process.standardError = try FileHandle(forWritingTo: stderr)
        try process.run()
        process.waitUntilExit()
        return Output(
            status: process.terminationStatus,
            stdout: try String(contentsOf: stdout, encoding: .utf8),
            stderr: try String(contentsOf: stderr, encoding: .utf8))
    }

    @discardableResult
    func add(_ name: String, _ amount: String, _ options: String...) throws -> String {
        let process = process(
            ["add", "--name", name, "--amount", amount, "--json"] + options)
        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        try #require(process.terminationStatus == 0)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let subscription = object?["subscription"] as? [String: Any]
        return try #require(subscription?["id"] as? String)
    }
}

/// 저장해 둔 출력과 비교한다. 일부러 바꿨다면 `DUES_RECORD=1 swift test`로 다시 저장한다.
func expectMatches(
    _ output: String, _ name: String, sourceLocation: SourceLocation = #_sourceLocation
) throws {
    var ids: [Substring] = []
    let stable = output.replacing(/[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}/) { match in
        if !ids.contains(match.output.0) { ids.append(match.output.0) }
        return "<id \((ids.firstIndex(of: match.output.0) ?? 0) + 1)>"
    }
    let file = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "Expected/\(name)")
    if ProcessInfo.processInfo.environment["DUES_RECORD"] != nil {
        try Data(stable.utf8).write(to: file)
        return
    }
    #expect(
        try stable == String(contentsOf: file, encoding: .utf8), sourceLocation: sourceLocation)
}
