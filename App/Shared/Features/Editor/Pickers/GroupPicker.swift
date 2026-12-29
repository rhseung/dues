import DuesCore
import SwiftUI

extension PaymentMethod {
    var label: String { last4.map { "\(name) •••• \($0)" } ?? name }
}

struct GroupPicker: View {
    let label: LocalizedStringResource
    @Binding var selection: UUID?
    let choices: [(id: UUID, name: String)]

    var body: some View {
        Picker(label, selection: valid) {
            Text(.commonNone).tag(UUID?.none)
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
