import AppKit
import DuesData
import SwiftUI

struct PhotoButton: View {
    let choose: (IconImage) -> Void

    var body: some View {
        Button("사진 고르기…") {
            let panel = NSOpenPanel()
            panel.message = "아이콘으로 쓸 사진을 고르세요."
            panel.allowedContentTypes = [.image]
            guard panel.runModal() == .OK, let url = panel.url else { return }
            guard let photo = (try? Data(contentsOf: url)).flatMap(IconImage.init(data:)) else {
                AppAlert(ImportError.unreadable).show()
                return
            }
            choose(photo)
        }
    }
}
