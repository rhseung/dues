import ArgumentParser
import DuesData
import Foundation

struct ImportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "import", abstract: "CSV나 App Store 구독 화면 이미지에서 구독을 가져옵니다.",
        discussion: """
            구글 시트는 CSV로 내보낸 파일을 읽습니다. 이름이 같은 구독이 있으면 건너뜁니다.
            먼저 --dry-run으로 결과를 확인하세요.
            """)

    @Argument(help: "CSV나 이미지 파일.", completion: .file()) var file: String
    @Flag(help: "이름이 같은 구독이 있어도 추가합니다.") var allowDuplicate = false
    @Flag(help: "저장하지 않고 결과만 봅니다.") var dryRun = false
    @OptionGroup var output: OutputOptions

    func run() async throws {
        let result = try await Service.open().importFile(
            URL(filePath: file), allowDuplicate: allowDuplicate, dryRun: dryRun)
        try output.write(result) { $0.text }
    }
}
