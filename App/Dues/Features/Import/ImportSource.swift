import AppKit
import DuesData
import UniformTypeIdentifiers

enum ImportSource: String, CaseIterable, Identifiable {
    case appStore = "App Store"
    case notion = "Notion"
    case googleSheets = "Google Sheets"
    case file = "파일"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .appStore: "bag"
        case .notion: "doc.text"
        case .googleSheets: "tablecells"
        case .file: "folder"
        }
    }

    var guide: String {
        switch self {
        case .appStore: "App Store의 구독 화면을 찍은 이미지를 고르세요. 이미지는 이 Mac에서만 읽어요."
        case .notion: "데이터베이스를 CSV로 내보내고 압축을 푼 다음 CSV 파일을 고르세요."
        case .googleSheets: "파일 > 다운로드 > CSV로 받은 파일을 고르세요."
        case .file: "이름과 금액 열이 있는 CSV 파일을 고르세요."
        }
    }

    var types: [UTType] {
        self == .appStore ? [.image] : [.commaSeparatedText, .tabSeparatedText, .plainText]
    }
}

struct ImportReview: Hashable {
    let title: String
    let result: ImportResult
}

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

    func readImport(_ url: URL, title: String) async {
        navigation.sheet = .importing
        do {
            let result = try await ImportFile.read(url, into: library, today: today)
            navigation.sheet = .importReview(ImportReview(title: title, result: result))
        } catch {
            navigation.sheet = nil
            AppAlert(error).show()
        }
    }

    func exportCSV() {
        save(named: "Dues.csv", type: .commaSeparatedText) {
            SheetExport.csv($0.library, today: $0.today)
        }
    }

    func exportBackup() {
        save(named: "Dues-\(today.iso).json", type: .json) {
            try Backup.data($0.library, now: .now)
        }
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
        do {
            return try Backup.library(from: try Data(contentsOf: url))
        } catch {
            AppAlert(error).show()
            return nil
        }
    }

    private func save(named name: String, type: UTType, _ data: (AppModel) throws -> Data) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [type]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data(self).write(to: url, options: .atomic)
        } catch {
            AppAlert(error).show()
        }
    }
}
