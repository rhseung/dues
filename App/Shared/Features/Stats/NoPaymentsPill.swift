import SwiftUI

struct NoPaymentsPill: View {
    var body: some View {
        Text(.statsNoPayments)
            .font(.panelNote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .frame(height: Metrics.monthPillHeight - 4)
            .background(Color.card, in: .capsule)
    }
}
