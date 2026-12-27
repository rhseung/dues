import DuesCore
import Foundation

/// Dues와 구글 시트 등이 내보낸 CSV를 읽는다.
public enum SheetImport {
    private enum Column: CaseIterable {
        case name, amount, currency, cycle, start, trialEnd, end, next, status, statusDay
        case category, list, paymentMethod, reminder, cancelURL, notes, people, plannedCancel

        var titles: [String] {
            switch self {
            case .name: ["이름", "서비스", "서비스명", "구독", "제목", "name", "service", "title"]
            case .amount: ["금액", "가격", "요금", "비용", "amount", "price", "cost", "fee"]
            case .currency: ["통화", "currency"]
            case .cycle: ["주기", "결제주기", "cycle", "billingcycle", "frequency", "period", "billing"]
            case .start: ["시작일", "가입일", "구독시작일", "startdate", "start", "since"]
            case .trialEnd: ["체험종료일", "trialend", "trialends"]
            case .end: ["종료일", "enddate", "end"]
            case .next:
                [
                    "다음결제", "다음결제일", "결제일", "갱신일", "nextpayment", "nextbilling", "renewal",
                    "renewaldate", "nextbillingdate", "duedate", "date",
                ]
            case .status: ["상태", "status"]
            case .statusDay: ["상태변경일"]
            case .category: ["카테고리", "분류", "category", "type"]
            case .list: ["목록", "list"]
            case .paymentMethod: ["결제수단", "카드", "paymentmethod", "card"]
            case .reminder: ["알림"]
            case .cancelURL: ["해지페이지", "cancelurl"]
            case .notes: ["메모", "비고", "notes", "note", "memo"]
            case .people: ["인원", "인원수", "people"]
            case .plannedCancel: ["해지예정일"]
            }
        }
    }

    private struct RowError: Error { let reason: String }

    public static func read(
        _ data: Data, into library: Library, today: CalendarDay
    ) throws -> ImportResult {
        guard let text = DelimitedText.decode(data) else { throw ImportError.unreadable }
        let rows = DelimitedText.rows(in: text)
        guard let header = rows.first else { throw ImportError.nothingFound }
        let columns = columns(in: header)
        if columns[.name] == nil { throw ImportError.missingColumn("이름") }
        if columns[.amount] == nil { throw ImportError.missingColumn("금액") }

        var result = ImportResult()
        for (index, row) in rows.enumerated().dropFirst() {
            let values = columns.compactMapValues { column -> String? in
                guard row.indices.contains(column) else { return nil }
                let value = row[column].trimmed
                return value.isEmpty ? nil : value
            }
            do {
                result.candidates.append(
                    try candidate(
                        values, base: library.preferences.baseCurrency, today: today))
            } catch let error as RowError {
                result.skipped.append(.init(line: index + 1, reason: error.reason))
            }
        }
        result.markExisting(in: library)
        return result
    }

    private static func columns(in header: [String]) -> [Column: Int] {
        let titles = header.map {
            $0.lowercased().filter { !$0.isWhitespace && !"_-()".contains($0) }
        }
        var result: [Column: Int] = [:]
        var used: Set<Int> = []
        func assign(_ matches: (String, String) -> Bool) {
            for column in Column.allCases where result[column] == nil {
                let found = titles.indices.first { index in
                    !used.contains(index) && column.titles.contains { matches(titles[index], $0) }
                }
                if let found {
                    result[column] = found
                    used.insert(found)
                }
            }
        }
        // 정확한 제목을 모두 맞춘 다음에 "월 요금"처럼 일부만 맞는 제목을 본다.
        assign { $0 == $1 }
        assign { $1.count >= 2 && $0.contains($1) }
        return result
    }

    private static func candidate(
        _ values: [Column: String], base: CurrencyCode, today: CalendarDay
    ) throws -> ImportCandidate {
        guard let name = values[.name] else { throw RowError(reason: "이름이 비어 있어요") }
        guard let amount = values[.amount] else { throw RowError(reason: "\(name): 금액이 비어 있어요") }
        let currency = values[.currency].flatMap { CurrencyCode($0) ?? LooseText.currency(in: $0) }
        guard let price = LooseText.money(amount, currency: currency, base: base) else {
            throw RowError(reason: "\(name): 금액을 읽을 수 없어요 (\(amount))")
        }
        var cycle = BillingCycle.monthly
        if let text = values[.cycle] {
            guard let found = LooseText.cycle(text) else {
                throw RowError(reason: "\(name): 결제 주기를 읽을 수 없어요 (\(text))")
            }
            cycle = found
        }
        func day(_ column: Column) throws -> CalendarDay? {
            guard let text = values[column] else { return nil }
            guard let day = LooseText.day(text) else {
                throw RowError(reason: "\(name): 날짜를 읽을 수 없어요 (\(text))")
            }
            return day
        }
        let start = try day(.start) ?? day(.next)
        var draft = SubscriptionDraft(
            name: name, price: price, cycle: cycle, startDay: start ?? today)
        draft.trialEndDay = try day(.trialEnd)
        draft.endDay = try day(.end)
        draft.plannedCancelDay = try day(.plannedCancel)
        draft.notes = values[.notes] ?? ""
        draft.cancelURL = values[.cancelURL].flatMap(URL.init(string:))
        draft.reminder = values[.reminder].flatMap(reminder) ?? .standard
        if let text = values[.people] {
            guard let people = Int(text), SubscriptionDraft.allowedPeople.contains(people) else {
                throw RowError(reason: "\(name): 인원을 읽을 수 없어요 (\(text))")
            }
            draft.people = people
        }
        guard draft.problems.isEmpty else { throw RowError(reason: "\(name): 날짜 순서가 맞지 않아요") }

        var candidate = ImportCandidate(draft: draft)
        candidate.assumesToday = start == nil
        candidate.listName = values[.list]
        candidate.categoryName = values[.category]
        candidate.paymentMethodName = values[.paymentMethod]
        candidate.status = status(values[.status], on: try day(.statusDay) ?? today)
        candidate.fillFromPreset()
        return candidate
    }

    private static func status(_ text: String?, on day: CalendarDay) -> Subscription.Status {
        guard let text = text?.lowercased() else { return .active }
        if ["해지", "취소", "cancel"].contains(where: text.contains) { return .canceled(on: day) }
        if ["보관", "archive"].contains(where: text.contains) { return .archived(on: day) }
        return .active
    }

    private static func reminder(_ text: String) -> Reminder? {
        if text == "off" { return .off }
        return Int(text).map(Reminder.daysBefore)
    }
}

extension ImportCandidate {
    mutating func fillFromPreset() {
        guard let preset = ServicePreset.matching(draft.name) else { return }
        draft.icon = preset.icon
        if categoryName == nil { categoryName = preset.categoryName }
    }
}
