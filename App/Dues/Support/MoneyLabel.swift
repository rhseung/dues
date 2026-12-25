import DuesData
import SwiftUI

/// 금액. 다른 통화로 내면 기본 통화로 얼마쯤인지 아래에 작게 보여 준다.
struct MoneyLabel: View {
    @Environment(AppModel.self) private var model
    let money: Money

    var body: some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(model.text(money))
            if let converted = model.convertedText(money) {
                Text(converted)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(.secondary)
                    .help("마지막으로 받은 환율로 계산했어요")
            }
        }
        .fontDesign(.rounded)
        .monospacedDigit()
        .lineLimit(1)
    }
}
