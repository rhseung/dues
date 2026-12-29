# Dues 작업 규칙

Mac, 아이폰, 아이패드용 구독 관리 앱과 CLI, MCP 서버. 계산과 저장은 Swift 패키지에 있고 앱은 화면만 맡는다.

## 명령

- `make setup`: Git 훅과 SwiftLint 설치
- `make format`: 형식 맞추기
- `make generate`: 폴더를 훑어 목록 파일 만들기. MCP 도구를 넣거나 지운 뒤에 돌린다
- `make check`: CI와 같은 검사 (생성 파일, 형식, 린트, 테스트, 두 앱 빌드)
- `swift test --filter <이름>`: 테스트 일부만 실행

## 구조

`App → DuesFeatures → DuesData → DuesCore`, `DuesCLI → DuesData → DuesCore`. 앱과 CLI는 서로 모른다.

- `Sources/DuesCore`: 순수 계산. Foundation만 import하고 현재 시각, 달력, 환율은 인자로 받는다.
- `Sources/DuesData`: SwiftData, 환율, 가져오기. `@Model` 객체는 이 모듈 밖으로 나가지 않는다.
- `Sources/DuesFeatures`: 화면 모델. 화면별 폴더에 상태와 동작을 두고 SwiftUI를 import하지 않는다.
- `Sources/DuesCLI`: `dues` 명령과 `dues mcp`. 문구는 `Sources/DuesCLIText`가 읽어 준다.
- `App/Shared`: 두 앱이 함께 쓰는 모델과 화면. AppKit과 UIKit을 import하지 않는다.
- `App/Dues`: Mac 앱. `App/DuesMobile`: 아이폰과 아이패드 앱.
- 두 앱은 `Support/Metrics.swift`(크기)와 `Support/Platform.swift`(기기 기능)에 같은 이름을 따로 정의하고, `App/Shared`는 그 이름만 쓴다.
- 각 폴더의 `Features/<화면>`: 화면별 폴더. 화면은 계산하지 않고 모양과 글자만 맡는다.

## 한 번만 선언하는 것

새 종류는 아래 자리에 넣고, 쓰는 쪽에서 종류를 따로 늘어놓지 않는다.

- 구독의 입력값: `DuesCLI`의 `SubscriptionField`. CLI 옵션과 MCP 스키마가 읽는다.
- MCP 도구: `Sources/DuesCLI/MCP/Tools`에 도구마다 파일 하나. 목록은 `make generate`가 만든다.
- 화면 문구: `App/Shared/Localizable.xcstrings`. Xcode가 키에서 만든 심볼로 쓴다(`subscriptions.add` →
  `Text(.subscriptionsAdd)`).
- CLI 문구: `Sources/DuesCLIText/Localizable.xcstrings`. `CLIText.copy("키")`로 쓴다.
- 설정 탭: `App/Shared/Features/Settings/SettingsTab.swift`. Mac, 아이폰, 아이패드의 설정이 읽는다.

## 규칙

- 금액은 `Money`, 결제일은 `CalendarDay`로 다룬다. 금액에 `Double`을 쓰지 않는다.
- 데이터에 대한 규칙은 `DuesCore`에, 한 화면에서만 쓰는 상태와 동작은 `DuesFeatures`의 `<화면>Model`에 둔다. 화면의
  `@State`는 시트, 포커스, 애니메이션처럼 보이는 것에만 쓴다. 이유는 `docs/decisions/0007-screen-models.md`.
- 저장소의 금액은 통화의 최소 단위 정수다. 이유는 `docs/decisions/0002-integer-amounts.md`.
- 모델 필드는 추가만 한다. CloudKit 운영 스키마는 지우거나 바꿀 수 없다.
- 사용자에게 보이는 문구는 한국어와 영어를 함께 카탈로그에 넣는다. 쓰기 전에 `docs/ui-writing.md`를 읽는다.
- CLI의 JSON 출력과 MCP 도구 정의는 공개 약속이다. 바꾸면 비교 테스트의 기준 출력도 함께 바꾼다.
- 파일 하나에는 밖에서 쓰는 타입을 하나만 두고, 파일 이름은 그 타입의 이름으로 짓는다.
- 쓰는 모듈은 파일마다 직접 import한다. `@_exported import`로 감추지 않는다.
- 버그를 고칠 때는 그 버그를 재현하는 테스트를 먼저 쓴다.
- 구현이 하나뿐인 프로토콜은 만들지 않는다.
- 되돌리기 어려운 기술 결정은 `docs/decisions/`에 한 쪽으로 남긴다.
- 공개 레포다. 실제 결제 내역, 팀 ID, `App/Config/Local.xcconfig`를 커밋하지 않는다.
