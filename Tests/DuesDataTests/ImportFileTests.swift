import DuesData
import Foundation
import Testing

@Suite struct ImportFileTests {
    @Test func brokenImagesAreReportedAsUnreadable() async throws {
        let file = temporaryDirectory().appendingPathExtension("png")
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("그림이 아님".utf8).write(to: file)
        await #expect(throws: ImportError.unreadable) {
            try await ImportFile.read(file, into: Library(), today: try day("2026-12-25"))
        }
    }

    @Test func missingImagesAreReportedAsMissing() async throws {
        let file = temporaryDirectory().appendingPathExtension("png")
        await #expect(throws: CocoaError.self) {
            try await ImportFile.read(file, into: Library(), today: try day("2026-12-25"))
        }
    }
}
