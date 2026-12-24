# Dues

매달 나가는 구독 결제를 달력 한 장으로 보여 주는 macOS 앱입니다. 같은 데이터를 다루는 명령줄 도구 `dues`와
MCP 서버가 함께 들어 있습니다.

아직 개발 중입니다. 배포 파일은 없고 직접 빌드해서 씁니다.

## 설치

macOS 26.6 이상과 Xcode 27.2 이상이 필요합니다.

```bash
make install
```

앱은 `/Applications`에, `dues`는 `~/.local/bin`에 들어갑니다. 위치는 `APPLICATIONS`와 `PREFIX`로 바꿀 수
있습니다.

### iCloud 동기화

유료 Apple Developer 계정이 있으면 동기화를 켠 앱을 빌드할 수 있습니다.

1. 개발자 사이트에서 앱 ID와 iCloud 컨테이너를 만들고 둘을 연결합니다.
2. `App/Config/Local.example.xcconfig`를 `Local.xcconfig`로 복사해 값을 채웁니다.
3. `make install ICLOUD=1`을 실행합니다.

## 개발

```bash
make setup
make check
```

구조와 규칙은 [AGENTS.md](AGENTS.md), 기술 결정은 [docs/decisions](docs/decisions)에 있습니다.

## 라이선스

[MIT](LICENSE)
