import ArgumentParser
import DuesCLIText
import Foundation

struct ImportCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "import", abstract: .shown("import.abstract"),
        discussion: .shown("import.discussion"))

    @Argument(help: .copy("import.file"), completion: .file()) var file: String
    @Flag(help: .copy("import.allow-duplicate")) var allowDuplicate = false
    @Flag(help: .copy("option.dry-run")) var dryRun = false
    @OptionGroup var output: OutputOptions

    func run() async throws {
        let result = try await Service.open().importFile(
            URL(filePath: file), allowDuplicate: allowDuplicate, dryRun: dryRun)
        try output.write(result) { $0.text }
    }
}
