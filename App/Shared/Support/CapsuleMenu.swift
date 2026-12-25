import SwiftUI

struct CapsuleMenu<Value: Hashable>: View {
    let label: String
    @Binding var selection: Value
    let options: [(value: Value, name: String)]

    var body: some View {
        let current = options.first { $0.value == selection }?.name ?? ""
        Menu {
            Picker(label, selection: $selection) {
                ForEach(options, id: \.value) { Text($0.name).tag($0.value) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 7) {
                Text(current)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .bold))
            }
            .font(.capsule)
            .padding(.horizontal, Metrics.capsuleHeight * 0.45)
            .frame(height: Metrics.capsuleHeight)
            .background(Color.control, in: .capsule)
            .contentShape(.capsule)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(label)
        .accessibilityValue(current)
    }
}
