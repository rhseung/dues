import DuesData
import SwiftUI

struct MissingRatesLabel: View {
    let total: Total

    var body: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        Label("\(codes) 환율이 없어 합계에서 빠졌어요", systemImage: "exclamationmark.triangle")
            .font(.panelNote.weight(.medium))
            .foregroundStyle(Color.increase)
            .frame(height: Metrics.monthPillHeight)
    }
}
