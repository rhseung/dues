import DuesCore
import SwiftUI

struct CyclePicker: View {
    @Binding var cycle: BillingCycle
    @State private var isCustom = false

    var body: some View {
        if Metrics.splitsWideRows {
            VStack(alignment: .trailing, spacing: 4) {
                choices
                // 빈 HStack도 간격을 차지해 주기가 가운데에서 밀린다.
                if isCustom { HStack(spacing: 8) { custom } }
            }
            .padding(.vertical, isCustom ? 8 : 0)
        } else {
            custom
            choices
        }
    }

    @ViewBuilder private var custom: some View {
        if isCustom, case .every(let count, let unit) = cycle {
            Stepper(
                "\(count)", value: Binding(get: { count }, set: { cycle = .every($0, unit) }),
                in: BillingCycle.allowedCounts
            )
            .fontDesign(.rounded)
            .fixedSize()
            Picker(
                .cycleUnit, selection: Binding(get: { unit }, set: { cycle = .every(count, $0) })
            ) {
                ForEach(BillingCycle.Unit.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .panelMenu()
        }
    }

    private var choices: some View {
        Picker(.fieldBillingCycle, selection: choice) {
            Text(.cycleMonthly).tag(Choice.monthly)
            Text(.cycleYearly).tag(Choice.yearly)
            Text(.cycleOnce).tag(Choice.once)
            Divider()
            Text(.cycleCustom).tag(Choice.custom)
        }
        .panelMenu()
        .onAppear { isCustom = ![.monthly, .yearly, .once].contains(cycle) }
    }

    private enum Choice { case monthly, yearly, once, custom }

    private var choice: Binding<Choice> {
        Binding(
            get: {
                switch cycle {
                case _ where isCustom: .custom
                case .monthly: .monthly
                case .yearly: .yearly
                case .once: .once
                default: .custom
                }
            },
            set: { new in
                isCustom = new == .custom
                switch new {
                case .monthly: cycle = .monthly
                case .yearly: cycle = .yearly
                case .once: cycle = .once
                case .custom: if cycle == .once { cycle = .monthly }
                }
            })
    }
}
