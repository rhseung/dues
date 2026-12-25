import DuesData
import PhotosUI
import SwiftUI

struct PhotoButton<Label: View>: View {
    let choose: (IconImage) -> Void
    @ViewBuilder let label: Label
    @State private var isPicking = false
    @State private var item: PhotosPickerItem?

    var body: some View {
        Button {
            isPicking = true
        } label: {
            label
        }
        .photosPicker(isPresented: $isPicking, selection: $item, matching: .images)
        .onChange(of: item) {
            guard let item else { return }
            self.item = nil
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                guard let photo = data.flatMap(IconImage.init(data:)) else {
                    AppAlert(ImportError.unreadable).show()
                    return
                }
                choose(photo)
            }
        }
    }
}
