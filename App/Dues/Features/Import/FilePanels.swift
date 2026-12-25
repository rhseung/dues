import AppKit
import DuesData

extension AppModel {
    func chooseImport(_ source: ImportSource) {
        let panel = NSOpenPanel()
        panel.message = source.guide
        panel.prompt = "가져오기"
        panel.allowedContentTypes = source.types
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let title = source == .file ? url.lastPathComponent : source.rawValue
        Task { await readImport(url, title: title) }
    }

    func chooseBackup() -> Library? {
        let panel = NSOpenPanel()
        panel.message = "되돌릴 Dues 백업 파일을 고르세요."
        panel.allowedContentTypes = [.json]
        if let folder = Backup.iCloudDriveDirectory,
            FileManager.default.fileExists(atPath: folder.path(percentEncoded: false))
        {
            panel.directoryURL = folder
        }
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return backup(at: url)
    }

    func save(_ file: (AppModel) throws -> ExportFile) {
        do {
            let file = try file(self)
            let panel = NSSavePanel()
            panel.nameFieldStringValue = file.name
            panel.allowedContentTypes = [file.type]
            guard panel.runModal() == .OK, let url = panel.url else { return }
            try file.data.write(to: url, options: .atomic)
        } catch {
            AppAlert(error).show()
        }
    }
}
