import DuesData
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

extension View {
    /// 고른 곳에 맞는 선택 화면을 띄우고, 고른 파일을 읽어 검토 화면으로 넘긴다.
    func importPickers(_ source: Binding<ImportSource?>) -> some View {
        modifier(ImportPickers(source: source))
    }
}

private struct ImportPickers: ViewModifier {
    @Environment(AppModel.self) private var model
    @Binding var source: ImportSource?
    @State private var photo: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: isChoosing(.appStore), selection: $photo, matching: .images
            )
            .onChange(of: photo) {
                guard let photo else { return }
                self.photo = nil
                read(photo)
            }
            .fileImporter(
                isPresented: isChoosing(.file), allowedContentTypes: ImportSource.file.types
            ) { result in
                switch result {
                case .success(let url): read(url)
                case .failure(let error): AppAlert(error).show()
                }
            }
    }

    private func isChoosing(_ choice: ImportSource) -> Binding<Bool> {
        Binding(get: { source == choice }, set: { if !$0, source == choice { source = nil } })
    }

    private func read(_ photo: PhotosPickerItem) {
        let type = photo.supportedContentTypes.first { $0.conforms(to: .image) } ?? .png
        Task {
            guard let data = try? await photo.loadTransferable(type: Data.self) else {
                return AppAlert(ImportError.unreadable).show()
            }
            await read(
                data, extension: type.preferredFilenameExtension ?? "png",
                title: String(localized: ImportSource.appStore.name))
        }
    }

    private func read(_ url: URL) {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            return AppAlert(ImportError.unreadable).show()
        }
        Task { await read(data, extension: url.pathExtension, title: url.lastPathComponent) }
    }

    /// 고른 파일은 잠깐만 읽을 수 있어서 옮겨 둔 다음 읽는다.
    private func read(_ data: Data, extension: String, title: String) async {
        let copy = URL.temporaryDirectory.appending(path: UUID().uuidString)
            .appendingPathExtension(`extension`)
        defer { try? FileManager.default.removeItem(at: copy) }
        do {
            try data.write(to: copy)
        } catch {
            return AppAlert(error).show()
        }
        await model.readImport(copy, title: title)
    }
}
