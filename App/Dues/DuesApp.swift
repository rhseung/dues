import SwiftUI

@main
struct DuesApp: App {
    var body: some Scene {
        Window("Dues", id: "main") {
            Text("Dues")
                .frame(width: 616, height: 478)
        }
        .windowResizability(.contentSize)
    }
}
