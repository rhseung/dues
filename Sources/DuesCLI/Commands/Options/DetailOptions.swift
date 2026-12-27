import ArgumentParser
import DuesData
import Foundation

extension Option {
    /// 이름과 도움말을 `SubscriptionField`의 선언에서 가져온다.
    init(_ field: SubscriptionField) where Value: ExpressibleByArgument {
        self.init(name: .customLong(field.optionName), help: ArgumentHelp(field.help))
    }

    init<Wrapped: ExpressibleByArgument>(_ field: SubscriptionField) where Value == Wrapped? {
        self.init(name: .customLong(field.optionName), help: ArgumentHelp(field.help))
    }
}

/// `add`와 `update`가 함께 받는 선택 항목.
struct DetailOptions: ParsableArguments {
    @Option(.every) var every: String?
    @Option(.trialEnd) var trialEnd: String?
    @Option(.end) var end: String?
    @Option(.plannedCancel) var plannedCancel: String?
    @Option(.list) var list: String?
    @Option(.category) var category: String?
    @Option(.paymentMethod) var paymentMethod: String?
    @Option(.reminder) var reminder: String?
    @Option(.notes) var notes: String?
    @Option(.cancelUrl) var cancelUrl: String?
    @Option(.people) var people: Int?

    func fields(
        name: String?, amount: String?, currency: String?, start: String?
    ) -> SubscriptionFields {
        var fields = SubscriptionFields()
        fields[.name] = name
        fields[.amount] = amount
        fields[.currency] = currency
        fields[.start] = start
        fields[.every] = every
        fields[.trialEnd] = trialEnd
        fields[.end] = end
        fields[.plannedCancel] = plannedCancel
        fields[.list] = list
        fields[.category] = category
        fields[.paymentMethod] = paymentMethod
        fields[.reminder] = reminder
        fields[.notes] = notes
        fields[.cancelUrl] = cancelUrl
        fields[.people] = people.map(String.init)
        return fields
    }
}
