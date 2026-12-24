import Foundation
import UniformTypeIdentifiers
import Vision

public enum ImportFile {
    /// 이미지는 App Store 구독 화면으로, 나머지는 CSV로 읽는다.
    public static func read(
        _ url: URL, into library: Library, today: CalendarDay
    ) async throws -> ImportResult {
        let type = UTType(filenameExtension: url.pathExtension)
        if type?.conforms(to: .image) == true {
            return try ReceiptImport.read(
                lines: try await lines(inImageAt: url), into: library, today: today)
        }
        return try SheetImport.read(try Data(contentsOf: url), into: library, today: today)
    }

    // 이미지는 Mac 안에서만 읽는다. 밖으로 보내지 않는다.
    private static func lines(inImageAt url: URL) async throws -> [String] {
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [
            Locale.Language(identifier: "ko-KR"), Locale.Language(identifier: "en-US"),
        ]
        // 서비스 이름을 사전에 있는 낱말로 고치지 않게 한다.
        request.usesLanguageCorrection = false
        return try await request.perform(on: url)
            // Vision의 원점은 왼쪽 아래다.
            .sorted { $0.topLeft.y > $1.topLeft.y }
            .compactMap { $0.topCandidates(1).first?.string }
    }
}
