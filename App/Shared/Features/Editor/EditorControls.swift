import DuesData
import SwiftUI

extension PaymentMethod {
    var label: String { last4.map { "\(name) •••• \($0)" } ?? name }
}

struct GroupPicker: View {
    let label: String
    @Binding var selection: UUID?
    let choices: [(id: UUID, name: String)]

    var body: some View {
        Picker(label, selection: valid) {
            Text("없음").tag(UUID?.none)
            ForEach(choices, id: \.id) { Text($0.name).tag(Optional($0.id)) }
        }
        .panelMenu()
    }

    // 지운 항목을 가리키던 구독은 "없음"으로 보인다.
    private var valid: Binding<UUID?> {
        Binding(
            get: { choices.contains { $0.id == selection } ? selection : nil },
            set: { selection = $0 })
    }
}

struct CurrencyPicker: View {
    @Environment(AppModel.self) private var model
    @Binding var currency: CurrencyCode

    var body: some View {
        let preferences = model.library.preferences
        let favorites = [preferences.baseCurrency] + preferences.favoriteCurrencies
        let top = Set(favorites + [currency]).sorted()
        // Picker는 가장 긴 항목만큼 넓어져서 코드만 보이는 Menu를 쓴다.
        Menu {
            Picker("통화", selection: $currency) {
                ForEach(top, id: \.self) { Text($0.menuLabel).tag($0) }
                Divider()
                ForEach(CurrencyCode.common.filter { !top.contains($0) }, id: \.self) {
                    Text($0.menuLabel).tag($0)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 4) {
                Text(currency.rawValue)
                // Mac의 Menu는 화살표를 스스로 붙인다.
                if Metrics.splitsWideRows {
                    Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                }
            }
        }
        .tint(.primary)
        .fixedSize()
        .accessibilityLabel("통화 \(currency.rawValue)")
    }
}

extension CurrencyCode {
    static let common: [CurrencyCode] = [
        "KRW", "USD", "EUR", "JPY", "GBP", "CNY", "TWD", "HKD", "SGD", "AUD", "CAD", "CHF", "INR",
        "THB", "VND", "IDR", "MYR", "PHP", "NZD", "SEK", "NOK", "DKK", "PLN", "CZK", "TRY", "BRL",
        "MXN", "ZAR", "AED",
    ].compactMap(CurrencyCode.init)

    var menuLabel: String {
        let name = Locale.current.localizedString(forCurrencyCode: rawValue)
        return name.map { "\(rawValue) \($0)" } ?? rawValue
    }
}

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
            Picker("단위", selection: Binding(get: { unit }, set: { cycle = .every(count, $0) })) {
                ForEach(BillingCycle.Unit.allCases, id: \.self) { Text($0.counter).tag($0) }
            }
            .panelMenu()
            Text("마다").foregroundStyle(.secondary).fixedSize()
        }
    }

    private var choices: some View {
        Picker("결제 주기", selection: choice) {
            Text("월간").tag(Choice.monthly)
            Text("연간").tag(Choice.yearly)
            Text("일회성").tag(Choice.once)
            Divider()
            Text("사용자 설정").tag(Choice.custom)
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

/// 켜면 아래에 날짜 줄과, 그 날짜에 무슨 일이 생기는지 알려 주는 설명이 나온다.
struct OptionalDayRows: View {
    let toggle: String
    let label: String
    @Binding var day: CalendarDay?
    let initial: CalendarDay
    let earliest: CalendarDay
    let explanation: String?

    var body: some View {
        PanelRow(label: toggle) {
            Toggle(toggle, isOn: Binding(get: { day != nil }, set: { day = $0 ? initial : nil }))
                .labelsHidden()
                .toggleStyle(.switch)
        }
        if let current = day {
            VStack(alignment: .leading, spacing: 0) {
                PanelRow(label: label) {
                    DatePicker(
                        label,
                        selection: Binding(get: { current.date }, set: { day = CalendarDay($0) }),
                        in: earliest.date..., displayedComponents: .date
                    )
                    .labelsHidden()
                }
                if let explanation {
                    Text(explanation)
                        .font(.panelNote)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 10)
                }
            }
        }
    }
}
