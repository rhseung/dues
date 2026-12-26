# TestFlight에 올리기

App Store Connect에 앱을 등록했다면 `make testflight`로 올릴 파일을 만들어 보고, `make testflight UPLOAD=1`로
올립니다. TestFlight 앱은 iCloud의 운영 저장소를 쓰기 때문에 먼저 CloudKit Console에서 스키마를 배포해야 합니다.
한 번 배포한 필드는 지우거나 바꿀 수 없습니다.

1. `scripts/build-app.sh macos Debug icloud`로 만든 앱을 `DUES_INIT_CLOUD_SCHEMA=1`로 실행해 개발 저장소에 모든
   필드를 만듭니다.
2. CloudKit Console에서 개발 스키마에 남은 시험용 항목이 없는지 보고 운영 저장소에 배포합니다.

아이폰과 아이패드 앱, Mac 앱을 차례로 올립니다. 하나만 올리려면 `PLATFORMS=macos`나 `PLATFORMS=ios`를 붙입니다.

빌드 번호는 커밋 수라서 `main`에서만 올릴 수 있습니다. 올린 빌드는 내부 테스터만 받을 수 있고 App Store 심사에는 쓸 수
없습니다.

## Mac 앱

TestFlight용 Mac 앱은 샌드박스를 켜고 빌드합니다. 데이터는 직접 빌드한 앱과 같은 `~/Library/Application Support/Dues`에
저장하므로 `dues` 명령과 MCP도 그대로 쓸 수 있습니다. 이유는 [결정 기록](decisions/0006-mac-sandbox.md)에 있습니다.

`dues` 명령은 앱 안의 `Contents/Helpers/dues`에 들어 있고 앱처럼 샌드박스를 켜고 서명합니다. 테스터는 설정 > 일반 >
명령줄 도구에서 설치합니다. `make testflight`는 앱에 이 명령이 없거나 샌드박스가 꺼져 있으면 멈춥니다. 앱에 넣은 이유는
[결정 기록](decisions/0009-cli-in-app.md)에 있습니다.

직접 빌드한 앱에서 iCloud 동기화를 켜면 개발 저장소에 연결됩니다. 한 데이터 폴더를 두 저장소에 번갈아 연결하지 않도록,
TestFlight 앱으로 바꿀 때는 설정에서 백업 파일을 저장하고 데이터 폴더를 옮겨 둔 다음 새 앱에서 되돌립니다. 그 뒤에
개발용 앱을 실행할 때는 `DUES_DATA_DIR`로 다른 폴더를 씁니다.
