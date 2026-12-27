import DuesCore
import Foundation

/// 사람이 적은 금액, 날짜, 주기를 읽는다. 확실하지 않으면 추측하지 않고 `nil`을 돌려준다.
enum LooseText {
    static func money(_ text: String, currency explicit: CurrencyCode?, base: CurrencyCode)
        -> Money?
    {
        guard let match = text.firstMatch(of: /[0-9][0-9.,]*/) else { return nil }
        let currency = explicit ?? currency(in: text) ?? base
        var digits = String(match.output)
        while digits.last == "." || digits.last == "," { digits.removeLast() }
        // "9,99"의 쉼표는 소수점이고 "1,000"의 쉼표는 자릿수 구분이다.
        if currency.minorUnitDigits == 2, !digits.contains("."),
            let decimal = digits.wholeMatch(of: /([0-9]+),([0-9]{2})/)
        {
            digits = "\(decimal.1).\(decimal.2)"
        }
        return Decimal(strict: digits.replacing(",", with: "")).flatMap { Money($0, currency) }
    }

    static func currency(in text: String) -> CurrencyCode? {
        let symbols: [(String, String)] = [
            ("₩", "KRW"), ("￦", "KRW"), ("원", "KRW"), ("€", "EUR"), ("£", "GBP"), ("円", "JPY"),
            ("¥", "JPY"), ("A$", "AUD"), ("C$", "CAD"), ("HK$", "HKD"), ("NT$", "TWD"),
            ("S$", "SGD"), ("$", "USD"),
        ]
        if let symbol = symbols.first(where: { text.contains($0.0) && $0.1 != "SGD" }) {
            // "US$"에도 "S$"가 들어 있다.
            return CurrencyCode(symbol.1)
        }
        let codes = Set(Locale.commonISOCurrencyCodes)
        return text.uppercased().matches(of: /\b[A-Z]{3}\b/).map { String($0.output) }
            .first(where: codes.contains).flatMap(CurrencyCode.init)
    }

    static func day(_ text: String) -> CalendarDay? {
        if let match = text.firstMatch(
            of: /([0-9]{4})\s*[-.\/년]\s*([0-9]{1,2})\s*[-.\/월]\s*([0-9]{1,2})/)
        {
            return day(match.1, match.2, match.3)
        }
        // 구글 시트의 기본 표기는 월이 먼저다. 월로 읽을 수 없을 때만 일이 먼저라고 본다.
        if let match = text.firstMatch(of: /([0-9]{1,2})[-.\/]([0-9]{1,2})[-.\/]([0-9]{4})/) {
            return day(match.3, match.1, match.2) ?? day(match.3, match.2, match.1)
        }
        if let match = text.firstMatch(
            of: /([A-Za-z]{3,9})\.?\s+([0-9]{1,2})(?:st|nd|rd|th)?,?\s+([0-9]{4})/)
        {
            return month(match.1).flatMap { day(match.3, "\($0)", match.2) }
        }
        if let match = text.firstMatch(of: /([0-9]{1,2})\s+([A-Za-z]{3,9})\.?,?\s+([0-9]{4})/) {
            return month(match.2).flatMap { day(match.3, "\($0)", match.1) }
        }
        return nil
    }

    /// 연도가 없는 날짜는 `today`부터 가장 먼저 오는 날로 읽는다.
    static func upcomingDay(_ text: String, today: CalendarDay) -> CalendarDay? {
        if let day = day(text) { return day }
        var found: (month: Int, day: Int)?
        if let match = text.firstMatch(of: /([0-9]{1,2})월\s*([0-9]{1,2})일/),
            let month = Int(match.1), let day = Int(match.2)
        {
            found = (month, day)
        } else if let match = text.firstMatch(of: /([A-Za-z]{3,9})\.?\s+([0-9]{1,2})\b/),
            let month = month(match.1), let day = Int(match.2)
        {
            found = (month, day)
        } else if let match = text.firstMatch(of: /\b([0-9]{1,2})\s+([A-Za-z]{3,9})/),
            let month = month(match.2), let day = Int(match.1)
        {
            found = (month, day)
        }
        guard let found else { return nil }
        return [today.year, today.year + 1].lazy
            .compactMap { CalendarDay(year: $0, month: found.month, day: found.day) }
            .first { $0 >= today }
    }

    static func cycle(_ text: String) -> BillingCycle? {
        let text = text.lowercased().filter { !$0.isWhitespace }
        if let cycle = BillingCycle(text: text) { return cycle }
        if let match = text.firstMatch(
            of: /([0-9]{1,3})(개월|달|월|months?|mo|년|years?|yr|주|weeks?|일|days?)/),
            let count = Int(match.1), BillingCycle.allowedCounts.contains(count),
            let unit = unit(String(match.2))
        {
            return .every(count, unit)
        }
        let words: [(BillingCycle, [String])] = [
            (.once, ["일회", "once", "one-time", "onetime", "lifetime", "평생"]),
            (.every(6, .month), ["반기", "semiannual", "half-year"]),
            (.every(3, .month), ["분기", "quarter"]),
            (.yearly, ["연간", "매년", "년", "연", "year", "annual"]),
            (.monthly, ["월간", "매월", "매달", "월", "달", "month"]),
            (.every(1, .week), ["매주", "주간", "주", "week"]),
            (.every(1, .day), ["매일", "daily"]),
        ]
        return words.first { $0.1.contains(where: text.contains) }?.0
    }

    private static func unit(_ text: String) -> BillingCycle.Unit? {
        switch text.first {
        case "개", "달", "월", "m": .month
        case "년", "y": .year
        case "주", "w": .week
        case "일", "d": .day
        default: nil
        }
    }

    private static func day(
        _ year: some StringProtocol, _ month: some StringProtocol, _ day: some StringProtocol
    ) -> CalendarDay? {
        guard let year = Int(year), let month = Int(month), let day = Int(day) else { return nil }
        return CalendarDay(year: year, month: month, day: day)
    }

    private static func month(_ name: some StringProtocol) -> Int? {
        let names = [
            "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
        ]
        return names.firstIndex(of: String(name.lowercased().prefix(3))).map { $0 + 1 }
    }
}
