import SwiftUI

struct CapsuleMenu<Value: Hashable>: View {
    let label: LocalizedStringResource
    @Binding var selection: Value
    let options: [(value: Value, name: Text)]
    /// 막대 안에서는 유리 없이 글자만 둔다.
    var isPlain = false

    var body: some View {
        let current = options.first { $0.value == selection }?.name ?? Text(verbatim: "")
        Menu {
            Picker(label, selection: $selection) {
                ForEach(options, id: \.value) { $0.name.tag($0.value) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: 7) {
                current
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .bold))
            }
            .font(isPlain ? .barTitle : .capsule)
            .padding(.horizontal, isPlain ? 0 : Metrics.capsulePadding + 1)
            .frame(height: Metrics.capsuleHeight)
            .glassEffect(isPlain ? .identity : .regular.interactive(), in: .capsule)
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
