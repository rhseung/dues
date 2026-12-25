import Foundation

extension URL {
    /// 샌드박스를 켠 Mac 앱에서도 사용자의 `~/Library`를 가리킨다. 그래야 CLI와 같은 파일을 연다.
    /// 앱이 여기서 열 수 있는 폴더는 `App/Config/TestFlight.entitlements`에 적은 것뿐이다.
    static var userLibraryDirectory: URL {
        #if os(macOS)
            // URL.libraryDirectory는 샌드박스 안에서 앱 전용 폴더를 돌려준다.
            if let home = getpwuid(getuid())?.pointee.pw_dir {
                return URL(filePath: String(cString: home), directoryHint: .isDirectory)
                    .appending(path: "Library", directoryHint: .isDirectory)
            }
        #endif
        return .libraryDirectory
    }
}
