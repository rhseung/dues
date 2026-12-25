#!/bin/bash
# 사용법: scripts/testflight.sh <export|upload>
# export는 올릴 파일을 만들어 권한만 확인하고, upload는 확인한 다음 App Store Connect에 올린다.
# Xcode에 Apple 계정이 로그인돼 있어야 한다.
set -euo pipefail
cd "$(dirname "$0")/.."

action="${1:-}"
case "$action" in
export | upload) ;;
*)
    echo "error: export나 upload를 적으세요." >&2
    exit 1
    ;;
esac
if [ "$action" = upload ] && [ -n "$(git status --porcelain)" ]; then
    echo "error: 커밋하지 않은 변경이 있습니다. 올린 빌드가 어느 커밋인지 알 수 있게 먼저 커밋하세요." >&2
    exit 1
fi

# 빌드 번호가 커밋 수라서 다른 브랜치에서 올리면 main의 번호와 겹칠 수 있다.
if [ "$action" = upload ] && [ "$(git branch --show-current)" != main ]; then
    echo "error: main에서만 올릴 수 있습니다." >&2
    exit 1
fi

source scripts/icloud-settings.sh Mobile-ICloud.entitlements
# App Store Connect는 같은 번호를 두 번 받지 않는다.
number="$(git rev-list --count HEAD)"
archive="build/TestFlight/Dues-$number.xcarchive"
rm -rf build/TestFlight
mkdir -p build/TestFlight

xcodebuild archive -quiet \
    -project App/Dues.xcodeproj -scheme DuesMobile -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
    -archivePath "$archive" "DUES_BUILD_NUMBER=$number" "${icloud_settings[@]}"

export_archive() {
    local options="build/TestFlight/$1.plist"
    plutil -create xml1 "$options"
    plutil -insert method -string app-store-connect "$options"
    plutil -insert destination -string "$1" "$options"
    plutil -insert teamID -string "$team" "$options"
    plutil -insert signingStyle -string automatic "$options"
    plutil -insert testFlightInternalTestingOnly -bool true "$options"
    plutil -insert manageAppVersionAndBuildNumber -bool false "$options"
    xcodebuild -exportArchive -allowProvisioningUpdates \
        -archivePath "$archive" -exportOptionsPlist "$options" \
        -exportPath "build/TestFlight/$1"
}

export_archive export
unzip -q build/TestFlight/export/*.ipa -d build/TestFlight/ipa
codesign -d --entitlements - --xml build/TestFlight/ipa/Payload/DuesMobile.app \
    > build/TestFlight/entitlements.plist
expect_production() {
    local actual
    actual="$(/usr/libexec/PlistBuddy -c "Print :$1" build/TestFlight/entitlements.plist)"
    if [ "$(tr '[:upper:]' '[:lower:]' <<< "$actual")" != production ]; then
        echo "error: $1 가 production이 아니라 $actual 입니다." >&2
        exit 1
    fi
}
expect_production aps-environment
expect_production com.apple.developer.icloud-container-environment
echo "빌드 $number: 운영 환경 권한을 확인했습니다."

if [ "$action" = upload ]; then
    export_archive upload
    echo "빌드 $number: 업로드했습니다. 처리가 끝나면 TestFlight에 나타납니다."
fi
