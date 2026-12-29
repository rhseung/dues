import ArgumentParser
import DuesCLIText
import Foundation

extension ArgumentHelp {
    static func copy(_ key: String) -> ArgumentHelp { ArgumentHelp(.shown(key)) }
}

extension String {
    /// 사람이 읽을 문구. 시스템 언어로 바로 바꾼다.
    static func shown(_ key: String, _ arguments: String...) -> String {
        CLIText.copy(key, arguments).string()
    }
}
