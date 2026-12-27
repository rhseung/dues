import DuesData
import UniformTypeIdentifiers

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
            name: "Dues.csv", type: .commaSeparatedText,
            data: SheetExport.csv(library, today: today))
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
