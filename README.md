# Dues

매달 나가는 구독 결제를 달력 한 장으로 보여 주는 Mac, 아이폰, 아이패드 앱입니다. 같은 데이터를 다루는 명령줄 도구 `dues`와
MCP 서버가 함께 들어 있습니다.

아직 개발 중입니다. 배포 파일은 없고 직접 빌드해서 씁니다.

## 설치

macOS 26.6 이상과 Xcode 27.2 이상이 필요합니다.

```bash
make install
```

앱은 `/Applications`에, `dues`는 `~/.local/bin`에 들어갑니다. 위치는 `APPLICATIONS`와 `PREFIX`로 바꿀 수
있습니다.

### 아이폰과 아이패드

`make ios`는 시뮬레이터용 앱을 만듭니다. 기기에 설치하려면 아래처럼 `Local.xcconfig`를 채운 다음 Xcode에서
`DuesMobile` 스킴을 실행하거나 `make ios ICLOUD=1`로 빌드합니다.

### iCloud 동기화

유료 Apple Developer 계정이 있으면 동기화를 켠 앱을 빌드할 수 있습니다.

1. 개발자 사이트에서 앱 ID와 iCloud 컨테이너를 만들고 둘을 연결합니다.
2. `App/Config/Local.example.xcconfig`를 `Local.xcconfig`로 복사해 값을 채웁니다.
3. `make install ICLOUD=1`을 실행합니다.

빌드한 다음 앱의 설정 > iCloud와 데이터에서 동기화를 켭니다. 계정이 없으면 같은 화면에서 iCloud Drive
자동 백업을 쓸 수 있습니다.

## 명령줄과 MCP

```bash
dues upcoming --days 7
dues add --name Netflix --amount 17000 --start 2026-12-09
dues import 구독.csv --dry-run
```

`dues import`는 구글 시트 등에서 내보낸 CSV, App Store 구독 화면을 찍은 이미지를 읽습니다. 모든 명령은
`--json`을 받습니다.

Claude Code에는 이렇게 연결합니다.

```bash
claude mcp add dues -- ~/.local/bin/dues mcp
```

데이터를 어디에 저장하고 무엇을 밖으로 보내는지는 [개인정보 처리방침](docs/privacy.md)에 있습니다.

## 개발

```bash
make setup
make check
```

구조와 규칙은 [AGENTS.md](AGENTS.md), 기술 결정은 [docs/decisions](docs/decisions)에 있습니다.

## 라이선스

[MIT](LICENSE)
