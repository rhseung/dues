import Foundation
import UniformTypeIdentifiers

enum ImportSource: CaseIterable, Identifiable {
    case appStore, file

    var id: Self { self }

    var name: LocalizedStringResource {
        switch self {
        case .appStore: .importSourceAppStore
        case .file: .importSourceFile
        }
    }

    /// 메뉴처럼 한 줄만 쓰는 곳의 이름.
    var nameWithNeeds: LocalizedStringResource {
        .importSourceWithNeeds(String(localized: name), String(localized: needs))
    }

    var symbol: String {
        switch self {
        case .appStore: "bag"
        case .file: "folder"
        }
    }

    /// 누르기 전에 준비할 것.
    var needs: LocalizedStringResource {
        switch self {
        case .appStore: .importSourceAppStoreNeeds
        case .file: .importSourceFileNeeds
        }
    }

    var guide: LocalizedStringResource {
        switch self {
        case .appStore: .importSourceAppStoreGuide(Device.name)
        case .file: .importSourceFileGuide
        }
    }

    var types: [UTType] {
        self == .appStore ? [.image] : [.commaSeparatedText, .tabSeparatedText, .plainText]
    }
}
