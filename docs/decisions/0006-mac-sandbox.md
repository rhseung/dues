# 0006. TestFlight용 Mac 앱은 샌드박스에서도 같은 폴더를 쓴다

2026-12-26

## 결정

App Store Connect에 올리는 Mac 앱은 샌드박스를 켜고, `com.apple.security.temporary-exception.files.home-relative-path.read-write`로
`~/Library/Application Support/Dues`와 iCloud Drive의 `Dues` 폴더만 연다. 직접 빌드한 앱은 샌드박스를 켜지 않는다.

## 이유

App Store Connect는 샌드박스를 켠 Mac 앱만 받는다. 샌드박스의 기본 저장 위치는 앱 전용 폴더라서 CLI와 MCP가 같은
데이터를 열 수 없다. 예외를 쓰면 저장 위치가 그대로여서 CLI를 고치거나 다시 서명하지 않아도 된다.

## 포기한 것

- 앱 그룹 폴더: Apple이 권하는 방법이다. macOS 15부터는 CLI도 같은 팀으로 서명해야 확인 창 없이 열 수 있어서,
  Apple Developer 계정 없이 빌드하는 사람은 쓰기 어렵다.

## 다시 볼 때

Mac 앱을 App Store에 내거나 외부 테스터에게 줄 때. 심사에서 이 예외가 필요한 이유를 설명해야 하고, 거절되면 앱 그룹으로
옮겨야 한다.
