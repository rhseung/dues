# TestFlight에 올리기

App Store Connect에 앱을 등록했다면 `make testflight`로 올릴 파일을 만들어 보고, `make testflight UPLOAD=1`로
올립니다. TestFlight 앱은 iCloud의 운영 저장소를 쓰기 때문에 먼저 CloudKit Console에서 스키마를 배포해야 합니다.
한 번 배포한 필드는 지우거나 바꿀 수 없습니다.

1. `scripts/build-app.sh macos Debug icloud`로 만든 앱을 `DUES_INIT_CLOUD_SCHEMA=1`로 실행해 개발 저장소에 모든
   필드를 만듭니다.
2. CloudKit Console에서 개발 스키마에 남은 시험용 항목이 없는지 보고 운영 저장소에 배포합니다.

빌드 번호는 커밋 수라서 `main`에서만 올릴 수 있습니다. 올린 빌드는 내부 테스터만 받을 수 있고 App Store 심사에는 쓸 수
없습니다.
