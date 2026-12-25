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
                Section("백업") {
                    Button("백업 파일 저장…") { save { try $0.backupExport() } }
                    Button("백업에서 되돌리기…") { isChoosingBackup = true }
                        .fileImporter(
                            isPresented: $isChoosingBackup, allowedContentTypes: [.json]
                        ) { result in
                            if case .success(let url) = result { restore(url) }
                        }
                }
                Section {
                    ForEach(ImportSource.allCases) { item in
                        Button("\(item.rawValue)에서 가져오기…") { source = item }
                    }
                    Button("CSV로 내보내기…") { save { $0.csvExport } }
                } header: {
                    Text("파일")
                } footer: {
                    Text("CSV에는 지금 가격만 담겨요. 가격 기록까지 옮기려면 백업 파일을 쓰세요.")
                }
                Section {
                    Button("모든 데이터 지우기…", role: .destructive) { isErasing = true }
                } footer: {
                    Text("구독, 가격 기록, 카테고리, 결제 수단, 목록이 모두 지워져요.")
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
                Text("iCloud 동기화")
                Text(
                    isAvailable
                        ? "같은 Apple 계정을 쓰는 Mac, iPhone, iPad끼리 구독을 맞춰요."
                        : "이 앱은 iCloud 없이 빌드됐어요. 아래 백업을 쓸 수 있어요.")
            }
            .disabled(!isAvailable)
            if isAvailable, settings.syncsWithICloud != Launch.shared.isSyncing {
                // 열려 있는 저장소의 동기화는 바꿀 수 없고, iOS 앱은 스스로 다시 열 수 없다.
                Text("앱을 완전히 닫았다가 다시 열면 바뀌어요.").foregroundStyle(.secondary)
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
