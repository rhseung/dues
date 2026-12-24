import AppKit
import DuesData
import SwiftUI

extension View {
    func compactMenu() -> some View { labelsHidden().pickerStyle(.menu).fixedSize() }
}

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
        .compactMenu()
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
        Menu(currency.rawValue) {
            Picker("통화", selection: $currency) {
                ForEach(top, id: \.self) { Text($0.menuLabel).tag($0) }
                Divider()
                ForEach(CurrencyCode.common.filter { !top.contains($0) }, id: \.self) {
                    Text($0.menuLabel).tag($0)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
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
        if isCustom, case .every(let count, let unit) = cycle {
            Stepper(
                "\(count)", value: Binding(get: { count }, set: { cycle = .every($0, unit) }),
                in: BillingCycle.allowedCounts)
            Picker("단위", selection: Binding(get: { unit }, set: { cycle = .every(count, $0) })) {
                ForEach(BillingCycle.Unit.allCases, id: \.self) { Text($0.counter).tag($0) }
            }
            .compactMenu()
            Text("마다").foregroundStyle(.secondary)
        }
        Picker("결제 주기", selection: choice) {
            Text("월간").tag(Choice.monthly)
            Text("연간").tag(Choice.yearly)
            Text("일회성").tag(Choice.once)
            Divider()
            Text("사용자 설정").tag(Choice.custom)
        }
        .compactMenu()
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

struct OptionalDayRow: View {
    let label: String
    @Binding var day: CalendarDay?
    let initial: CalendarDay
    let earliest: CalendarDay

    var body: some View {
        PanelRow(label: label) {
            if let current = day {
                DatePicker(
                    label,
                    selection: Binding(get: { current.date }, set: { day = CalendarDay($0) }),
                    in: earliest.date..., displayedComponents: .date
                )
                .labelsHidden()
            }
            Toggle(label, isOn: Binding(get: { day != nil }, set: { day = $0 ? initial : nil }))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(.accentPurple)
        }
    }
}

struct IconEditor: View {
    @Binding var icon: ServiceIcon

    private static let colors = [
        "E5484D", "FF9F0A", "FFC800", "30A46C", "0A84FF", "7C6CF6", "BF5AF2", "FA2D48", "1C1C1E",
        "8E8E93",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(
                "글자나 이모지 (비우면 로고)",
                text: Binding(
                    get: { icon.symbol ?? "" },
                    set: { icon.symbol = $0.isEmpty ? nil : String($0.prefix(2)) }))
            HStack(spacing: 6) {
                ForEach(Self.colors, id: \.self) { hex in
                    Button {
                        icon.colorHex = hex
                    } label: {
                        Circle().fill(Color(hex: hex)).frame(width: 20, height: 20)
                            .overlay {
                                if icon.colorHex == hex {
                                    Circle().strokeBorder(.primary, lineWidth: 2)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("색 \(hex)")
                    .accessibilityAddTraits(icon.colorHex == hex ? .isSelected : [])
                }
                ColorPicker(
                    "다른 색",
                    selection: Binding(
                        get: { Color(hex: icon.tint) },
                        set: { icon.colorHex = NSColor($0).hex }),
                    supportsOpacity: false
                )
                .labelsHidden()
            }
        }
        .padding(14)
    }
}
