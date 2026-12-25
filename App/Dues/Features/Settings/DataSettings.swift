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
            Section("파일") {
                LabeledContent("구독 가져오기") {
                    Menu("고르기…") {
                        ForEach(ImportSource.allCases) { source in
                            Button("\(source.rawValue): \(source.needs)") {
                                openWindow(id: "main")
                                model.chooseImport(source)
                            }
                        }
                    }
                    .fixedSize()
                }
                LabeledContent {
                    Button("내보내기…") { model.save { $0.csvExport } }
                } label: {
                    Text("CSV로 내보내기")
                    Text("지금 가격만 담겨요. 가격 기록까지 옮기려면 백업 파일을 쓰세요.")
                }
            }
            Section {
                LabeledContent {
                    Button("지우기…", role: .destructive) { isErasing = true }
                } label: {
                    Text("모든 데이터 지우기")
                    Text("구독, 가격 기록, 카테고리, 결제 수단, 목록이 모두 지워져요.")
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
                Text("iCloud 동기화")
                Text(
                    isAvailable
                        ? "같은 Apple 계정을 쓰는 Mac, iPhone, iPad끼리 구독을 맞춰요."
                        : "이 앱은 iCloud 없이 빌드됐어요. 아래 백업을 쓸 수 있어요.")
            }
            .disabled(!isAvailable)
            if isAvailable, settings.syncsWithICloud != Launch.shared.isSyncing {
                LabeledContent("앱을 다시 열면 바뀌어요") {
                    Button("다시 열기", action: relaunch)
                }
            } else {
                SyncStatus()
            }
        }
    }

    private var backup: some View {
        @Bindable var settings = settings
        let hasDrive = Backup.iCloudDriveDirectory != nil
        return Section("백업") {
            Toggle(isOn: $settings.backsUpToICloudDrive) {
                Text("iCloud Drive에 자동 백업")
                Text(
                    hasDrive
                        ? "구독이 바뀔 때마다 iCloud Drive의 Dues 폴더에 저장해요."
                        : "이 Mac에서 iCloud Drive가 꺼져 있어요.")
            }
            .disabled(!hasDrive)
            .onChange(of: settings.backsUpToICloudDrive) { model.backUp() }
            LabeledContent("백업 파일") {
                Button("저장…") { model.save { try $0.backupExport() } }
                Button("되돌리기…") { restoring = model.chooseBackup() }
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
