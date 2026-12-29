import DuesData
import SwiftUI

struct DataSettings: View {
    @Environment(AppModel.self) private var model
    @Environment(LocalSettings.self) private var settings
    @Environment(\.openWindow) private var openWindow
    @State private var isErasing = false
    @State private var restoring: Library?

    var body: some View {
        Form {
            sync
            backup
            Section(.dataFiles) {
                LabeledContent(.dataImport) {
                    Menu(.dataChooseMenu) {
                        ForEach(ImportSource.allCases) { source in
                            Button(source.nameWithNeeds) {
                                openWindow(id: "main")
                                model.chooseImport(source)
                            }
                        }
                    }
                    .fixedSize()
                }
                LabeledContent {
                    Button(.dataExportMenu) { model.save { $0.csvExport } }
                } label: {
                    Text(.dataExportCsv)
                    Text(.dataCsvNote)
                }
            }
            Section {
                LabeledContent {
                    Button(.tableDeleteMenu, role: .destructive) { isErasing = true }
                } label: {
                    Text(.dataErase)
                    Text(.dataEraseNote)
                }
            }
        }
        .dataDialogs(isErasing: $isErasing, restoring: $restoring)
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
                LabeledContent(.dataReopenNote) {
                    Button(.dataReopen, action: relaunch)
                }
            } else {
                SyncStatus()
            }
        }
    }

    private var backup: some View {
        @Bindable var settings = settings
        let hasDrive = Backup.iCloudDriveDirectory != nil
        return Section(.dataBackup) {
            Toggle(isOn: $settings.backsUpToICloudDrive) {
                Text(.dataAutoBackup)
                Text(
                    hasDrive ? .dataAutoBackupNote : .dataAutoBackupUnavailable)
            }
            .disabled(!hasDrive)
            .onChange(of: settings.backsUpToICloudDrive) { model.backUp() }
            LabeledContent(.dataBackupFile) {
                Button(.dataSaveMenu) { model.save { try $0.backupExport() } }
                Button(.dataRestoreMenu) { restoring = model.chooseBackup() }
            }
        }
    }

    private func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        Task {
            do {
                _ = try await NSWorkspace.shared.openApplication(
                    at: Bundle.main.bundleURL, configuration: configuration)
                NSApp.terminate(nil)
            } catch {
                AppAlert(error).show()
            }
        }
    }
}
