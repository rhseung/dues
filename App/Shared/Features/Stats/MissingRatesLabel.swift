import DuesCore
import SwiftUI

struct MissingRatesLabel: View {
    let total: Total

    var body: some View {
        let codes = total.missingRates.map(\.rawValue).sorted().joined(separator: ", ")
        Label(.statsMissingRates(codes), systemImage: "exclamationmark.triangle")
            .font(.panelNote.weight(.medium))
            .foregroundStyle(Color.increase)
            .frame(height: Metrics.monthPillHeight)
    }
}
