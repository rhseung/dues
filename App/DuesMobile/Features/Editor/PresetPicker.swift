import DuesData
import SwiftUI

struct PresetPicker: View {
    @Environment(\.isWide) private var isWide
    let startDay: CalendarDay
    @Binding var sheet: Sheet?
    @State private var query = ""
    @State private var source: ImportSource?

    var body: some View {
        VStack(spacing: 0) {
            SheetBar(title: "구독 추가") {
                Button("취소") { sheet = nil }.buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } trailing: {
                EmptyView()
            }
            ScrollView {
                PresetList(
                    query: query, startDay: startDay, columns: isWide ? 3 : 2, sheet: $sheet,
                    importFrom: { source = $0 }
                )
                .padding(.horizontal, isWide ? 24 : 16)
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.immediately)
            .fadingScroll()
            SearchField(prompt: "서비스 검색", text: $query)
                .onSubmit { sheet = PresetList.submit(query, startDay: startDay) }
                .frame(maxWidth: 400)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
        }
        .importPickers($source)
    }
}
