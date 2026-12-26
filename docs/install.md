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
