import DuesCore
import Foundation
import ImageIO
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
                lines: try await lines(in: try Data(contentsOf: url)), into: library, today: today)
        }
        return try SheetImport.read(try Data(contentsOf: url), into: library, today: today)
    }

    // 이미지는 기기 안에서만 읽는다. 밖으로 보내지 않는다.
    private static func lines(in image: Data) async throws -> [String] {
        guard let source = CGImageSourceCreateWithData(image as CFData, nil),
            CGImageSourceCreateImageAtIndex(source, 0, nil) != nil
        else { throw ImportError.unreadable }
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [
            Locale.Language(identifier: "ko-KR"), Locale.Language(identifier: "en-US"),
        ]
        // 서비스 이름을 사전에 있는 낱말로 고치지 않게 한다.
        request.usesLanguageCorrection = false
        return try await recognize(image, with: request)
            // Vision의 원점은 왼쪽 아래다.
            .sorted { $0.topLeft.y > $1.topLeft.y }
            .compactMap { $0.topCandidates(1).first?.string }
    }

    // 멀쩡한 이미지에서도 인식 모델을 준비하다가 실패할 때가 있어 한 번 더 해 본다.
    private static func recognize(
        _ image: Data, with request: RecognizeTextRequest
    ) async throws -> [RecognizedTextObservation] {
        if let found = try? await request.perform(on: image) { return found }
        do {
            return try await request.perform(on: image)
        } catch {
            throw ImportError.recognitionFailed
        }
    }
}
