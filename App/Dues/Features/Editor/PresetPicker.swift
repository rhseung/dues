import DuesCore
import SwiftUI

struct PresetPicker: View {
    let startDay: CalendarDay
    @Environment(AppModel.self) private var model
    @Binding var sheet: Sheet?
    @State private var query = ""
    @FocusState private var isSearching: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                PresetList(
                    query: query, startDay: startDay, columns: 2, sheet: $sheet,
                    importFrom: model.chooseImport
                )
                .padding(Spacing.edge)
            }
            .fadingScroll()
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    TextField(.presetsSearch, text: $query)
                        .textFieldStyle(.plain)
                        .focused($isSearching)
                        .onSubmit { sheet = PresetList.submit(query, startDay: startDay) }
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color.group, in: .capsule)
                Button(.commonCancel) { sheet = nil }
                    .keyboardShortcut(.cancelAction)
                    .controlSize(.large)
            }
            .padding(Spacing.edge)
        }
        .frame(width: 428, height: 456)
        .onAppear { isSearching = true }
    }
}
