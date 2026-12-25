import DuesData
import UniformTypeIdentifiers

enum ImportSource: String, CaseIterable, Identifiable {
    case appStore = "App Store"
    case file = "파일"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .appStore: "bag"
        case .file: "folder"
        }
    }

    /// 누르기 전에 준비할 것.
    var needs: String {
        switch self {
        case .appStore: "구독 화면을 캡처한 이미지"
        case .file: "구글 시트 등에서 내보낸 CSV"
        }
    }

    var guide: String {
        switch self {
        case .appStore:
            "아이폰의 설정 > 내 이름 > 구독 화면을 캡처한 이미지를 고르세요. 이미지는 이 \(Device.name)에서만 읽어요."
        case .file:
            "이름과 금액 열이 있는 CSV 파일을 고르세요. 구글 시트는 파일 > 다운로드에서 CSV로 받을 수 있어요."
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

    var csvExport: ExportFile {
        ExportFile(
            name: "Dues.csv", type: .commaSeparatedText, data: SheetExport.csv(library, today: today))
    }

    func backupExport() throws -> ExportFile {
        ExportFile(
            name: "Dues-\(today.iso).json", type: .json, data: try Backup.data(library, now: .now))
    }

    func backup(at url: URL) -> Library? {
        do {
            return try Backup.library(from: try Data(contentsOf: url))
        } catch {
            AppAlert(error).show()
            return nil
        }
    }
}

struct ExportFile {
    let name: String
    let type: UTType
    let data: Data
}
