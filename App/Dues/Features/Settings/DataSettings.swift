import DuesData
import SwiftUI

struct DataSettings: View {
    @Environment(AppModel.self) private var model
    @State private var isErasing = false

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    Button("지우기…", role: .destructive) { isErasing = true }
                } label: {
                    Text("모든 데이터 지우기")
                    Text("구독, 가격 기록, 카테고리, 결제 수단, 목록이 모두 지워져요.")
                }
            }
        }
        .confirmationDialog("모든 데이터를 지울까요?", isPresented: $isErasing) {
            Button("모두 지우기", role: .destructive) { model.perform { try $0.eraseEverything() } }
            Button("취소", role: .cancel) {}
        } message: {
            Text("되돌릴 수 없어요. iCloud 동기화를 켰다면 다른 Mac에서도 지워져요.")
        }
    }
}
