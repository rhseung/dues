import DuesData
import SwiftUI

struct NoPaymentsPill: View {
    var body: some View {
        Text("결제가 없어요")
            .font(.panelNote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .frame(height: Metrics.monthPillHeight - 4)
            .background(Color.card, in: .capsule)
    }
}
