import Foundation

public struct YearMonth: Hashable, Sendable, Comparable {
    public let year: Int
    public let month: Int

    public init?(year: Int, month: Int) {
        guard (1...9999).contains(year), (1...12).contains(month) else { return nil }
        self.init(uncheckedYear: year, month: month)
    }

    init(uncheckedYear year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    /// `yyyy-MM`.
    public init?(iso text: String) {
        guard let match = text.wholeMatch(of: /([0-9]{4})-([0-9]{2})/),
            let year = Int(match.1), let month = Int(match.2)
        else { return nil }
        self.init(year: year, month: month)
    }

    public var iso: String {
        let paddedYear = String(repeating: "0", count: max(0, 4 - String(year).count)) + "\(year)"
        return paddedYear + (month < 10 ? "-0\(month)" : "-\(month)")
    }

    public var dayCount: Int {
        switch month {
        case 2: year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }

    public var firstDay: CalendarDay { day(1) }
    public var lastDay: CalendarDay { day(dayCount) }
    public var days: ClosedRange<CalendarDay> { firstDay...lastDay }

    /// 그달에 없는 날짜는 말일로 당긴다.
    public func day(_ day: Int) -> CalendarDay {
        CalendarDay(uncheckedYear: year, month: month, day: min(max(day, 1), dayCount))
    }

    public func adding(months: Int) -> YearMonth {
        let index = year * 12 + (month - 1) + months
        return YearMonth(uncheckedYear: index / 12, month: index % 12 + 1)
    }

    public func months(until other: YearMonth) -> Int {
        (other.year - year) * 12 + other.month - month
    }

    public static func < (left: Self, right: Self) -> Bool {
        (left.year, left.month) < (right.year, right.month)
    }
}
