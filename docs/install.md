# 설치

macOS 26.6 이상과 Xcode 27.2 이상이 필요합니다.

```bash
make install
```

앱은 `/Applications`에 들어가고, 앱에 든 `dues`를 가리키는 링크가 `~/.local/bin`에 생깁니다. 위치는
`APPLICATIONS`와 `PREFIX`로 바꿀 수 있습니다. 앱 없이 `dues`만 쓰려면 `make install-cli`를 실행합니다.

TestFlight로 받은 앱에서는 설정 > 일반 > 명령줄 도구에서 `dues`를 설치합니다.

## 아이폰과 아이패드

`make ios`는 시뮬레이터용 앱을 만듭니다. 기기에 설치하려면 아래처럼 `Local.xcconfig`를 채운 다음 Xcode에서
`DuesMobile` 스킴을 실행하거나 `make ios ICLOUD=1`로 빌드합니다.

## iCloud 동기화

유료 Apple Developer 계정이 있으면 동기화를 켠 앱을 빌드할 수 있습니다.

1. 개발자 사이트에서 앱 ID와 iCloud 컨테이너를 만들고 둘을 연결합니다.
2. `App/Config/Local.example.xcconfig`를 `Local.xcconfig`로 복사해 값을 채웁니다.
3. `make install ICLOUD=1`을 실행합니다.

빌드한 다음 앱의 설정 > iCloud와 데이터에서 동기화를 켭니다. 계정이 없으면 같은 화면에서 iCloud Drive
자동 백업을 쓸 수 있습니다.

## TestFlight 없이 오래 쓰기

TestFlight로 받은 앱은 올린 날부터 90일이 지나면 열리지 않습니다. `make direct`는 자신의 유료 개발자 계정으로 서명한 앱을
만들어 `build/Direct`에 두고, 언제까지 열리는지 알려 줍니다. 하나만 만들려면 `PLATFORMS=ios`나 `PLATFORMS=macos`를 붙입니다.

- **아이폰과 아이패드:** Ad Hoc으로 서명합니다. 계정에 등록한 기기에만 설치되고, 길어야 1년 동안 열립니다. 배포 인증서가 먼저
  만료되면 그날까지입니다.
- **Mac:** Developer ID로 서명합니다. 18년 동안 열립니다. 공증은 하지 않으므로 내려받아 다른 Mac에 옮기면 열리지 않을 수
  있습니다.

두 앱 모두 TestFlight 앱과 같은 iCloud 운영 저장소를 쓰므로, 먼저 [스키마를 배포](testflight.md)해야 합니다.
인증서와 프로파일이 없으면 Xcode가 계정에 새로 만듭니다. 아이폰용 `.ipa`에는 팀 ID와 등록한 기기의 식별자가 들어 있으니 공개된
곳에 올리지 마세요.
