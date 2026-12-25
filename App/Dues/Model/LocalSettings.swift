import AppKit
import DuesData
import Foundation
import Observation

/// 이 Mac에만 적용되는 설정. 기기 사이에 맞추는 설정은 `Preferences`에 있다.
@Observable
final class LocalSettings {
    var hidesDecimals: Bool { didSet { defaults.set(hidesDecimals, forKey: Key.hidesDecimals) } }
    var abbreviates: Bool { didSet { defaults.set(abbreviates, forKey: Key.abbreviates) } }
    var menuBarOnly: Bool { didSet { defaults.set(menuBarOnly, forKey: Key.menuBarOnly) } }
    var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Key.hasOnboarded) } }
    var syncsWithICloud: Bool { didSet { defaults.set(syncsWithICloud, forKey: Key.iCloud) } }
    var backsUpToICloudDrive: Bool {
        didSet { defaults.set(backsUpToICloudDrive, forKey: Key.backup) }
    }
    /// 메인 창을 기본 너비에서 늘린 만큼.
    var extraWidth: Double { didSet { defaults.set(extraWidth, forKey: Key.extraWidth) } }
    var reminders: ReminderSettings {
        didSet { defaults.set(try? JSONEncoder().encode(reminders), forKey: Key.reminders) }
    }

    private enum Key {
        static let hidesDecimals = "hidesDecimals"
        static let abbreviates = "abbreviatesAmounts"
        static let menuBarOnly = "menuBarOnly"
        static let hasOnboarded = "hasOnboarded"
        static let iCloud = "syncsWithICloud"
        static let backup = "backsUpToICloudDrive"
        static let extraWidth = "mainWindowExtraWidth"
        static let reminders = "reminders"
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hidesDecimals = defaults.object(forKey: Key.hidesDecimals) as? Bool ?? true
        abbreviates = defaults.bool(forKey: Key.abbreviates)
        menuBarOnly = defaults.bool(forKey: Key.menuBarOnly)
        hasOnboarded = defaults.bool(forKey: Key.hasOnboarded)
        syncsWithICloud = defaults.bool(forKey: Key.iCloud)
        backsUpToICloudDrive = defaults.bool(forKey: Key.backup)
        extraWidth = defaults.double(forKey: Key.extraWidth)
        reminders =
            defaults.data(forKey: Key.reminders)
            .flatMap { try? JSONDecoder().decode(ReminderSettings.self, from: $0) }
            ?? ReminderSettings()
    }

    func applyActivationPolicy() {
        NSApp.setActivationPolicy(menuBarOnly ? .accessory : .regular)
        // 정책을 바꾸면 열려 있던 설정 창이 뒤로 숨는다.
        NSApp.activate()
    }
}
