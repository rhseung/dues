import DuesData
import PhotosUI
import SwiftUI

struct PhotoButton: View {
    let choose: (IconImage) -> Void
    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker("사진 고르기…", selection: $item, matching: .images)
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
