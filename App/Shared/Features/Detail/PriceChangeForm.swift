import Charts
import DuesCore
import DuesFeatures
import SwiftUI

struct PriceChangeForm: View {
    @State private var form: PriceChangeModel
    @Binding var isPresented: Bool

    init(_ form: PriceChangeModel, isPresented: Binding<Bool>) {
        _form = State(initialValue: form)
        _isPresented = isPresented
    }

    var body: some View {
        Form {
            Group {
                TextField(.pricesNewAmount(form.currency.rawValue), text: $form.amountText)
                    .amountKeyboard().fontDesign(.rounded)
                DatePicker(
                    .pricesEffectiveDay,
                    selection: Binding(
                        get: { form.day.date }, set: { form.day = CalendarDay($0) }),
                    in: form.earliestDay.date..., displayedComponents: .date)
                Button(.commonAdd) { if form.add() { isPresented = false } }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!form.canAdd)
            }
            .settingsRows()
        }
    }
}
