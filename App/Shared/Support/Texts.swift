import DuesCore
import DuesData
import Foundation

extension CalendarDay {
    var longText: String { text(.dateTime.year().month(.abbreviated).day()) }

    /// `12월 27일 (일)`
    var shortText: String {
        text(.dateTime.month(.abbreviated).day().weekday(.abbreviated))
    }

    /// `12월 9일 수요일`
    var title: String { text(.dateTime.month(.wide).day().weekday(.wide)) }

    /// 연도가 바로 옆에 보이는 자리에 쓴다.
    var monthAndDay: String { text(.dateTime.month(.abbreviated).day()) }

    /// 월요일부터 일요일까지의 짧은 이름.
    static var weekdays: [String] {
        let fromSunday = Calendar.shown.shortStandaloneWeekdaySymbols
        return Array(fromSunday.dropFirst() + fromSunday.prefix(1))
    }

    var date: Date { date(hour: 12, in: .current) }

    init(_ date: Date) { self.init(date, in: .current) }

    func countdown(from today: CalendarDay) -> String {
        let days = today.days(until: self)
        return String(localized: days == 0 ? .dateCountdownToday : .dateCountdown(days))
    }

    func relativeText(from today: CalendarDay) -> LocalizedStringResource {
        .days(until: today.days(until: self))
    }

    private func text(_ style: Date.FormatStyle) -> String {
        var style = style
        style.calendar = .shown
        return date.formatted(style)
    }
}

extension Calendar {
    /// 결제일은 기기의 달력과 상관없이 양력으로 적는다.
    fileprivate static var shown: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        return calendar
    }
}

extension LocalizedStringResource {
    static func days(until days: Int) -> LocalizedStringResource {
        switch days {
        case 0: .dateToday
        case 1: .dateTomorrow
        case ..<0: .dateDaysAgo(-days)
        default: .dateDaysLater(days)
        }
    }
}

extension YearMonth {
    var title: String {
        var style = Date.FormatStyle.dateTime.year().month(.wide)
        style.calendar = .shown
        return firstDay.date.formatted(style)
    }

    /// `index`는 1월이 0이다.
    static func name(ofMonth index: Int) -> String {
        Calendar.shown.shortStandaloneMonthSymbols[index]
    }
}

extension BillingCycle {
    var label: LocalizedStringResource {
        switch self {
        case .once: .cycleOnce
        case .monthly: .cycleMonthly
        case .yearly: .cycleYearly
        case .every(1, .week): .cycleWeekly
        case .every(1, .day): .cycleDaily
        case .every(let count, .day): .cycleEveryDays(count)
        case .every(let count, .week): .cycleEveryWeeks(count)
        case .every(let count, .month): .cycleEveryMonths(count)
        case .every(let count, .year): .cycleEveryYears(count)
        }
    }
}

extension BillingCycle.Unit {
    var label: LocalizedStringResource {
        switch self {
        case .day: .cycleUnitDays
        case .week: .cycleUnitWeeks
        case .month: .cycleUnitMonths
        case .year: .cycleUnitYears
        }
    }
}

extension Subscription.Phase {
    var label: LocalizedStringResource {
        switch self {
        case .trial: .phaseTrial
        case .active: .phaseActive
        case .ended: .phaseEnded
        case .canceled: .phaseCanceled
        case .archived: .phaseArchived
        }
    }
}

extension SubscriptionKind {
    var label: LocalizedStringResource {
        switch self {
        case .thisMonth: .kindThisMonth
        case .trial: .kindTrial
        case .yearly: .kindYearly
        case .foreign: .kindForeign
        case .shared: .kindShared
        case .stopped: .kindStopped
        }
    }
}

extension ReminderTime {
    var label: String {
        let clock = CalendarDay(.now)
            .date(hour: hour, minute: minute, in: .current)
        return String(
            localized: .reminderAt(
                String(localized: Reminder.daysBefore(daysBefore).label),
                clock.formatted(.dateTime.hour().minute())))
    }
}

extension Reminder {
    var label: LocalizedStringResource {
        switch self {
        case .standard: .reminderDefault
        case .off: .commonNone
        case .daysBefore(0): .reminderSameDay
        case .daysBefore(let days): .reminderDaysBefore(days)
        }
    }
}

extension ReminderSettings {
    /// 구독마다 따로 정하지 않았을 때 언제 알리는지.
    var defaultLabel: LocalizedStringResource {
        let times = [first, second].compactMap(\.self)
        guard isEnabled, let first = times.first else {
            return .reminderDefaultWith(String(localized: .commonNone))
        }
        return times.count > 1
            ? .reminderDefaultWithMore(first.label, times.count - 1)
            : .reminderDefaultWith(first.label)
    }
}

extension ImportResult.Skipped.Reason {
    var label: LocalizedStringResource {
        switch self {
        case .noName: .importReasonNoName
        case .noAmount(let name): .importReasonNoAmount(name)
        case .badAmount(let name, let text): .importReasonBadAmount(name, text)
        case .badCycle(let name, let text): .importReasonBadCycle(name, text)
        case .badDay(let name, let text): .importReasonBadDay(name, text)
        case .badPeople(let name, let text): .importReasonBadPeople(name, text)
        case .badOrder(let name): .importReasonBadOrder(name)
        }
    }
}

extension ImportError.Column {
    var label: LocalizedStringResource {
        switch self {
        case .name: .fieldName
        case .amount: .fieldAmount
        }
    }
}
