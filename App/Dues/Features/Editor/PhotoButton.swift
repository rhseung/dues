import AppKit
import DuesData
import SwiftUI

struct PhotoButton<Label: View>: View {
    let choose: (IconImage) -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button {
            let panel = NSOpenPanel()
            panel.message = String(localized: .iconPhotoGuide)
            panel.allowedContentTypes = [.image]
            guard panel.runModal() == .OK, let url = panel.url else { return }
            guard let photo = (try? Data(contentsOf: url)).flatMap(IconImage.init(data:)) else {
                AppAlert(ImportError.unreadable).show()
                return
            }
            choose(photo)
        } label: {
            label
        }
    }
}
