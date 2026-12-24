import DuesData
import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @State private var month: YearMonth
    @State private var sheet: Sheet?

    init(today: CalendarDay) { _month = State(initialValue: today.yearMonth) }

    var body: some View {
        @Bindable var model = model
        CalendarView(month: $month, sheet: $sheet)
            .frame(width: 616, height: 426)
            .toolbar { MainToolbar(sheet: $sheet) }
            .sheet(item: $sheet) { SheetContent(current: $0, sheet: $sheet) }
            .alert(item: $model.alert) { alert in
                Alert(title: Text(alert.title), message: Text(alert.message))
            }
            .focusedSceneValue(\.sheet, $sheet)
            #if DEBUG
                .onAppear { sheet = sheet ?? DebugScreen.sheet(in: model) }
            #endif
    }
}

struct MainToolbar: ToolbarContent {
    @Environment(AppModel.self) private var model
    @Binding var sheet: Sheet?

    var body: some ToolbarContent {
        @Bindable var model = model
        ToolbarItem(placement: .navigation) {
            Picker("목록", selection: $model.listFilter) {
                Text("전체").tag(UUID?.none)
                ForEach(model.library.lists) { Text($0.name).tag(Optional($0.id)) }
            }
            .pickerStyle(.menu)
            .help("목록 바꾸기")
        }
    }
}

extension FocusedValues {
    @Entry var sheet: Binding<Sheet?>?
}
