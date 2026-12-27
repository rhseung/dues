import DuesCore
import SwiftUI

struct RatesSection: View {
    @Environment(AppModel.self) private var model
    @State private var isRefreshing = false

    var body: some View {
        Section {
            LabeledContent("마지막 업데이트") {
                if let date = model.rates?.fetchedAt {
                    Text(date, format: .dateTime.month().day().hour().minute())
                } else {
                    Text("아직 받지 못했어요")
                }
            }
            LabeledContent("환율 새로고침") {
                Button(isRefreshing ? "받는 중…" : "지금 업데이트") {
                    isRefreshing = true
                    Task {
                        await model.refreshRates(force: true)
                        isRefreshing = false
                    }
                }
                .disabled(isRefreshing)
            }
        } header: {
            Text("환율")
        } footer: {
            Text("환율은 하루 한 번 자동으로 받아 와요. 실제 결제 금액과 조금 다를 수 있어요.")
        }
    }
}
