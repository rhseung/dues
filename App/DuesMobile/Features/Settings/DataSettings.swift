import DuesData
import SwiftUI
import UniformTypeIdentifiers

struct DataSettings: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @State private var isErasing = false
    @State private var isChoosingBackup = false
    @State private var isExporting = false
    @State private var restoring: Library?
    @State private var source: ImportSource?
    @State private var export: ExportFile?

    var body: some View {
        Form {
            Group {
                sync
                Section(.dataBackup) {
                    Button(.dataSaveBackup) { save { try $0.backupExport() } }
                    Button(.dataRestoreBackup) { isChoosingBackup = true }
                        .fileImporter(
                            isPresented: $isChoosingBackup, allowedContentTypes: [.json]
                        ) { result in
                            if case .success(let url) = result { restore(url) }
                        }
                }
                Section {
                    ForEach(ImportSource.allCases) { item in
                        Button(.importFromMenu(String(localized: item.name))) { source = item }
                    }
                    Button(.dataExportCsvMenu) { save { $0.csvExport } }
                } header: {
                    Text(.dataFiles)
                } footer: {
                    Text(.dataCsvNote)
                }
                Section {
                    Button(.dataEraseMenu, role: .destructive) { isErasing = true }
                } footer: {
                    Text(.dataEraseNote)
                }
            }
            .settingsRows()
        }
        .dataDialogs(isErasing: $isErasing, restoring: $restoring)
        .importPickers($source)
        .fileExporter(
            isPresented: $isExporting, document: export.map { ExportDocument(data: $0.data) },
            contentType: export?.type ?? .json, defaultFilename: export?.name
        ) { result in
            if case .failure(let error) = result { AppAlert(error).show() }
        }
    }

    private var sync: some View {
        @Bindable var settings = settings
        let isAvailable = Launch.cloudContainer != nil
        return Section {
            Toggle(isOn: $settings.syncsWithICloud) {
                Text(.dataSync)
                Text(
                    isAvailable ? .dataSyncNote : .dataSyncUnavailable)
            }
            .disabled(!isAvailable)
            if isAvailable, settings.syncsWithICloud != Launch.shared.isSyncing {
                // 열려 있는 저장소의 동기화는 바꿀 수 없고, iOS 앱은 스스로 다시 열 수 없다.
                Text(.dataQuitAndReopenNote).foregroundStyle(.secondary)
            } else {
                SyncStatus()
            }
        }
    }

    private func save(_ file: (AppModel) throws -> ExportFile) {
        do {
            export = try file(model)
            isExporting = true
        } catch {
            AppAlert(error).show()
        }
    }

    private func restore(_ url: URL) {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        restoring = model.backup(at: url)
    }
}

private nonisolated struct ExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .commaSeparatedText]
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
