import ArgumentParser
import DuesData
import Foundation

struct DetailOptions: ParsableArguments {
    @Option(help: "결제 주기. once, 1month, 1year, 2week, 30day.") var every: String?
    @Option(help: "체험 종료일. 이날 처음 결제합니다. 지우려면 none.") var trialEnd: String?
    @Option(help: "마지막으로 결제할 수 있는 날. 지우려면 none.") var end: String?
    @Option(help: "목록 이름. 지우려면 none.") var list: String?
    @Option(help: "카테고리 이름. 지우려면 none.") var category: String?
    @Option(help: "결제 수단 이름. 지우려면 none.") var paymentMethod: String?
    @Option(help: "default, off, 또는 며칠 전에 알릴지.") var reminder: String?
    @Option(help: "메모. 지우려면 none.") var notes: String?
    @Option(help: "해지 페이지 주소. 지우려면 none.") var cancelUrl: String?
    @Option(help: "함께 내는 인원. 1부터 20. 금액은 나누기 전 금액으로 적습니다.") var people: Int?

    var fields: SubscriptionFields {
        SubscriptionFields(
            every: every, trialEnd: trialEnd, end: end, list: list, category: category,
            paymentMethod: paymentMethod, reminder: reminder, notes: notes, cancelUrl: cancelUrl,
            people: people)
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

    @Option(help: "서비스 이름.") var name: String
    @Option(help: "한 번에 내는 금액. 쉼표 없이 적습니다.") var amount: String
    @Option(help: "통화 코드. 없으면 기본 통화.") var currency: String?
    @Option(help: "시작일. yyyy-MM-dd.") var start: String
    @OptionGroup var details: DetailOptions
    @Flag(help: "이름과 시작일이 같은 구독이 있어도 추가합니다.") var allowDuplicate = false
    @OptionGroup var options: WriteOptions

    func run() throws {
        var fields = details.fields
        fields.name = name
        fields.amount = amount
        fields.currency = currency
        fields.start = start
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
    @Option(help: "서비스 이름.") var name: String?
    @Option(help: "한 번에 내는 금액.") var amount: String?
    @Option(help: "통화 코드.") var currency: String?
    @Option(help: "시작일. yyyy-MM-dd.") var start: String?
    @OptionGroup var details: DetailOptions
    @OptionGroup var options: WriteOptions

    func run() throws {
        var fields = details.fields
        fields.name = name
        fields.amount = amount
        fields.currency = currency
        fields.start = start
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
