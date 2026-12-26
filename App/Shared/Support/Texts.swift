import DuesData
import Foundation

extension CalendarDay {
    var longText: String { "\(String(year))년 \(month)월 \(day)일" }

    /// `12월 27일 (일)`
    var shortText: String { "\(month)월 \(day)일 (\(Self.weekdays[weekdayFromMonday]))" }

    static let weekdays = ["월", "화", "수", "목", "금", "토", "일"]

    var date: Date { date(hour: 12, in: .current) }

    init(_ date: Date) { self.init(date, in: .current) }

    func countdown(from today: CalendarDay) -> String {
        let days = today.days(until: self)
        return days == 0 ? "D-Day" : "D-\(days)"
    }

    func relativeText(from today: CalendarDay) -> String {
        switch today.days(until: self) {
        case 0: "오늘"
        case 1: "내일"
        case let days where days < 0: "\(-days)일 전"
        case let days: "\(days)일 후"
        }
    }
}

extension YearMonth {
    var title: String { "\(String(year))년 \(month)월" }
}

extension BillingCycle {
    var label: String {
        switch self {
        case .once: "일회성"
        case .monthly: "월간"
        case .yearly: "연간"
        case .every(1, .week): "매주"
        case .every(1, .day): "매일"
        case .every(let count, let unit): "\(count)\(unit.counter)마다"
        }
    }
}

extension BillingCycle.Unit {
    var counter: String {
        switch self {
        case .day: "일"
        case .week: "주"
        case .month: "개월"
        case .year: "년"
        }
    }
}

extension Subscription.Phase {
    var label: String {
        switch self {
        case .trial: "체험"
        case .active: "활성"
        case .ended: "종료됨"
        case .canceled: "해지됨"
        case .archived: "보관됨"
        }
    }
}

extension SubscriptionKind {
    var label: String {
        switch self {
        case .thisMonth: "이번 달"
        case .trial: "무료 체험"
        case .yearly: "연간 결제"
        case .foreign: "해외 결제"
        case .shared: "같이 내는 구독"
        case .stopped: "해지와 보관"
        }
    }
}

extension ReminderTime {
    var label: String {
        let day = daysBefore == 0 ? "당일" : "\(daysBefore)일 전"
        let half = hour < 12 ? "오전" : "오후"
        let minutes = minute < 10 ? "0\(minute)" : "\(minute)"
        return "\(day), \(half) \(hour % 12 == 0 ? 12 : hour % 12):\(minutes)"
    }
}

extension Reminder {
    var label: String {
        switch self {
        case .standard: "기본값"
        case .off: "없음"
        case .daysBefore(0): "당일"
        case .daysBefore(let days): "\(days)일 전"
        }
    }
}

extension ReminderSettings {
    /// 구독마다 따로 정하지 않았을 때 언제 알리는지.
    var defaultLabel: String {
        let times = [first, second].compactMap(\.self)
        guard isEnabled, let first = times.first else { return "기본값 (없음)" }
        return "기본값 (\(first.label)\(times.count > 1 ? " 외 1번" : ""))"
    }
}
