import DuesCore
import Foundation
import Testing

@Suite struct ReminderTests {
    let seoul = TimeZone(identifier: "Asia/Seoul") ?? .gmt

    func plan(
        _ subscriptions: [Subscription], _ settings: ReminderSettings = .init(),
        at iso: String = "2026-12-25", hour: Int = 12
    ) throws -> [PlannedReminder] {
        ReminderPlan.reminders(
            for: subscriptions, settings: settings, now: try day(iso).date(hour: hour, in: seoul),
            in: seoul)
    }

    @Test func remindsTheDayBeforeWithinSixtyDays() throws {
        let reminders = try plan([try makeSubscription(start: "2026-01-09")])
        #expect(reminders.map(\.day.iso) == ["2027-01-08", "2027-02-08"])
        #expect(reminders.allSatisfy { $0.kind == .charge })
    }

    @Test func passedTimesAreSkipped() throws {
        let subscription = try makeSubscription(start: "2026-11-26")
        #expect(try plan([subscription], hour: 8).first?.day.iso == "2026-12-25")
        #expect(try plan([subscription], hour: 9).first?.day.iso == "2027-01-25")
    }

    @Test func subscriptionCanOverrideOrSilence() throws {
        var subscription = try makeSubscription(start: "2026-01-09")
        subscription.reminder = .daysBefore(3)
        var settings = ReminderSettings()
        settings.second = ReminderTime(daysBefore: 0, hour: 8, minute: 30)
        #expect(try plan([subscription], settings).first?.day.iso == "2027-01-06")
        #expect(try plan([subscription], settings).count == 2)
        subscription.reminder = .standard
        #expect(try plan([subscription], settings).count == 4)
        subscription.reminder = .off
        #expect(try plan([subscription], settings).isEmpty)
        settings.isEnabled = false
        subscription.reminder = .standard
        #expect(try plan([subscription], settings).isEmpty)
    }

    @Test func trialEndIsRemindedEvenWithoutDefaultReminders() throws {
        let trial = try makeSubscription(start: "2026-12-05", trialEnd: "2027-01-05")
        var settings = ReminderSettings()
        settings.first = nil
        let reminders = try plan([trial], settings)
        #expect(reminders.map(\.kind) == [.trialEnd])
        #expect(reminders.map(\.day.iso) == ["2027-01-04"])
        settings.remindsTrialEnd = false
        #expect(try plan([trial], settings).isEmpty)
    }

    @Test func nearestRemindersWinWhenThereAreTooMany() throws {
        let daily = try (0..<3).map {
            try makeSubscription("매일 \($0)", cycle: .every(1, .day), start: "2026-01-01")
        }
        let reminders = try plan(daily)
        #expect(reminders.count == ReminderPlan.limit)
        #expect(Set(reminders.map(\.id)).count == reminders.count)
        #expect(try #require(reminders.last).day < day("2027-01-20"))
    }
}
