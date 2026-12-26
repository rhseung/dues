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

struct WriteOptions: ParsableArguments {
    @Flag(help: "저장하지 않고 결과만 봅니다.") var dryRun = false
    @OptionGroup var output: OutputOptions

    func write(_ change: ChangeOutput, _ verb: String) throws {
        try output.write(change) {
            ($0.saved ? verb : "저장하지 않음") + "\t" + $0.subscription.line
        }
    }
}

struct AddCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "add", abstract: "구독을 추가합니다.")

    @Option(.name) var name: String
    @Option(.amount) var amount: String
    @Option(.currency) var currency: String?
    @Option(.start) var start: String
    @OptionGroup var details: DetailOptions
    @Flag(help: "이름과 시작일이 같은 구독이 있어도 추가합니다.") var allowDuplicate = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        let fields = details.fields(
            name: name, amount: amount, currency: currency, start: start)
        try options.write(
            try Service.open().add(fields, allowDuplicate: allowDuplicate, dryRun: options.dryRun),
            "추가함")
    }
}

struct UpdateCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "update", abstract: "구독을 고칩니다.",
        discussion: "금액을 바꾸면 오늘부터의 가격으로 기록하고, 지난 결제는 예전 금액으로 남깁니다.")

    @Argument(help: "구독 id.") var id: String
    @Option(.name) var name: String?
    @Option(.amount) var amount: String?
    @Option(.currency) var currency: String?
    @Option(.start) var start: String?
    @OptionGroup var details: DetailOptions
    @OptionGroup var options: WriteOptions

    func run() throws {
        let fields = details.fields(
            name: name, amount: amount, currency: currency, start: start)
        try options.write(
            try Service.open().update(id, fields, dryRun: options.dryRun), "고침")
    }
}

struct StatusCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status", abstract: "구독을 해지, 보관하거나 다시 활성으로 돌립니다.")

    @Argument(help: "구독 id.") var id: String
    @Argument(help: "active, canceled, archived 중 하나.") var status: String
    @Option(help: "해지하거나 보관한 날. 없으면 오늘.") var on: String?
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().setStatus(id, status, on: on, dryRun: options.dryRun), "바꿈")
    }
}

struct DeleteCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "delete", abstract: "구독과 지출 기록을 영구 삭제합니다.")

    @Argument(help: "구독 id.") var id: String
    @Flag(help: "정말 지웁니다.") var yes = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        try options.write(
            try Service.open().delete(id, confirmed: yes, dryRun: options.dryRun), "지움")
    }
}
