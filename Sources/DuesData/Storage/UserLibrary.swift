import Foundation

extension URL {
    /// 샌드박스를 켠 Mac 앱에서도 사용자의 홈 폴더를 가리킨다. 그래야 CLI와 같은 파일을 연다.
    /// 앱이 여기서 열 수 있는 폴더는 `App/Config/TestFlight.entitlements`에 적은 것뿐이다.
    static var userHomeDirectory: URL {
        #if os(macOS)
            // URL.homeDirectory는 샌드박스 안에서 앱 전용 폴더를 돌려준다.
            if let home = getpwuid(getuid())?.pointee.pw_dir {
                return URL(filePath: String(cString: home), directoryHint: .isDirectory)
            }
        #endif
        return .homeDirectory
    }

    static var userLibraryDirectory: URL {
        #if os(macOS)
            return .userHomeDirectory.appending(path: "Library", directoryHint: .isDirectory)
        #else
            return .libraryDirectory
        #endif
    }
}
