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
        #expect(reminders.allSatisfy { $0.kind == .charge(won(17_000)) })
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
        #expect(reminders.map(\.kind) == [.trialEnd(won(17_000))])
        #expect(reminders.map(\.day.iso) == ["2027-01-04"])
        settings.remindsTrialEnd = false
        #expect(try plan([trial], settings).isEmpty)
    }

    @Test func plannedCancelIsRemindedThreeDaysAndOneDayBefore() throws {
        var subscription = try makeSubscription(start: "2026-01-09")
        subscription.plannedCancelDay = try day("2027-06-30")
        subscription.cancelURL = URL(string: "https://example.com/cancel")
        subscription.reminder = .off
        var settings = ReminderSettings()
        settings.isEnabled = false
        let reminders = try plan([subscription], settings)
        #expect(reminders.map(\.day.iso) == ["2027-06-27", "2027-06-29"])
        #expect(reminders.allSatisfy { $0.kind == .plannedCancel(subscription.cancelURL) })
        #expect(try plan([subscription], settings, at: "2027-06-28").count == 1)
        // 해지 예정일은 결제를 멈추지 않는다.
        #expect(try chargeDays(subscription, "2027-07-01", "2027-07-31") == ["2027-07-09"])

        subscription.status = .canceled(on: try day("2026-12-25"))
        #expect(try plan([subscription], settings).isEmpty)
    }

    @Test func plannedCancelCountAndTimesCanChange() throws {
        var subscription = try makeSubscription(start: "2026-01-09")
        subscription.plannedCancelDay = try day("2027-01-20")
        subscription.reminder = .off
        var settings = ReminderSettings()
        settings.plannedCancel[1].hour = 20
        settings.plannedCancelCount = 3
        #expect(settings.plannedCancel.map(\.daysBefore) == [3, 1, 0])
        #expect(settings.plannedCancel.map(\.hour) == [9, 20, 20])
        // 같은 날에도 시각이 다르면 두 번 알린다.
        settings.plannedCancel[2].daysBefore = 1
        settings.plannedCancel[2].hour = 8
        let reminders = try plan([subscription], settings)
        #expect(reminders.map(\.day.iso) == ["2027-01-17", "2027-01-19", "2027-01-19"])
        #expect(Set(reminders.map(\.id)).count == 3)
        settings.plannedCancelCount = 1
        #expect(settings.plannedCancel.map(\.daysBefore) == [3])
        settings.plannedCancelCount = 0
        #expect(try plan([subscription], settings).isEmpty)
        settings.plannedCancelCount = 9
        #expect(settings.plannedCancel.count == 5)
    }

    @Test func plannedCancelIsNotCrowdedOutByCharges() throws {
        var daily = try (0..<3).map {
            try makeSubscription("매일 \($0)", cycle: .every(1, .day), start: "2026-01-01")
        }
        daily[0].plannedCancelDay = try day("2027-12-01")
        let reminders = try plan(daily)
        #expect(reminders.count == ReminderPlan.limit)
        #expect(reminders.suffix(2).map(\.day.iso) == ["2027-11-28", "2027-11-30"])
    }

    @Test func settingsSavedBeforePlannedCancelKeepTheirValues() throws {
        let saved = Data(
            #"{"isEnabled":false,"second":{"daysBefore":7,"hour":8,"minute":30},"remindsTrialEnd":false}"#
                .utf8)
        let settings = try JSONDecoder().decode(ReminderSettings.self, from: saved)
        #expect(!settings.isEnabled && !settings.remindsTrialEnd)
        #expect(settings.first == nil)
        #expect(settings.second == ReminderTime(daysBefore: 7, hour: 8, minute: 30))
        #expect(settings.plannedCancel == ReminderSettings().plannedCancel)
        let again = try JSONDecoder().decode(
            ReminderSettings.self, from: try JSONEncoder().encode(settings))
        #expect(again == settings)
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
