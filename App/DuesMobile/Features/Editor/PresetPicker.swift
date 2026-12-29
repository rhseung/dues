import DuesCore
import SwiftUI

struct PresetPicker: View {
    @Environment(\.isWide) private var isWide
    let startDay: CalendarDay
    @Binding var sheet: Sheet?
    @State private var query = ""
    @State private var source: ImportSource?

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: Text(.subscriptionsAdd)) {
                Button(.commonCancel) { sheet = nil }.buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } trailing: {
                EmptyView()
            }
            ScrollView {
                PresetList(
                    query: query, startDay: startDay, columns: isWide ? 3 : 2, sheet: $sheet,
                    importFrom: { source = $0 }
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.immediately)
            .fadingScroll()
            SearchField(prompt: .presetsSearch, text: $query)
                .onSubmit { sheet = PresetList.submit(query, startDay: startDay) }
                .frame(maxWidth: 400)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
        }
        .importPickers($source)
    }
}
