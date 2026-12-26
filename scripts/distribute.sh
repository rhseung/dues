#!/bin/bash
# 사용법: scripts/distribute.sh <ios|macos> <export|upload|direct>
# export는 TestFlight에 올릴 파일을 만들어 권한만 확인하고, upload는 확인한 다음 App Store Connect에 올린다.
# direct는 TestFlight 없이 설치할 앱을 만든다. ios는 Ad Hoc, macos는 Developer ID로 서명한다.
# Xcode에 Apple 계정이 로그인돼 있어야 한다.
set -euo pipefail
cd "$(dirname "$0")/.."

platform="${1:-}"
case "$platform" in
ios)
    scheme=DuesMobile destination='generic/platform=iOS'
    entitlements=Mobile-ICloud.entitlements push=aps-environment
    ;;
macos)
    scheme=Dues destination='generic/platform=macOS'
    entitlements=TestFlight.entitlements push=com.apple.developer.aps-environment
    ;;
*)
    echo "error: ios나 macos를 적으세요." >&2
    exit 1
    ;;
esac
action="${2:-}"
case "$action" in
export | upload) channel=TestFlight ;;
direct) channel=Direct ;;
*)
    echo "error: export, upload, direct 중 하나를 적으세요." >&2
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

source scripts/icloud-settings.sh "$entitlements"
if [ "$platform" = macos ]; then
    icloud_settings+=(DUES_APP_SANDBOX=YES "DUES_CLI_ENTITLEMENTS=$PWD/App/Config/CLI.entitlements")
fi
# App Store Connect는 같은 번호를 두 번 받지 않는다.
number="$(git rev-list --count HEAD)"
output="build/$channel/$platform"
archive="$output/Dues-$number.xcarchive"
rm -rf "$output"
mkdir -p "$output"

xcodebuild archive -quiet \
    -project App/Dues.xcodeproj -scheme "$scheme" -configuration Release \
    -destination "$destination" -derivedDataPath build/DerivedData \
    -archivePath "$archive" "DUES_BUILD_NUMBER=$number" "${icloud_settings[@]}"

case "$channel-$platform" in
TestFlight-*) method=app-store-connect ;;
Direct-ios) method=release-testing ;;
Direct-macos) method=developer-id ;;
esac

export_archive() {
    local options="$output/$1.plist"
    plutil -create xml1 "$options"
    plutil -insert method -string "$method" "$options"
    plutil -insert destination -string "$1" "$options"
    plutil -insert teamID -string "$team" "$options"
    plutil -insert signingStyle -string automatic "$options"
    if [ "$channel" = TestFlight ]; then
        plutil -insert testFlightInternalTestingOnly -bool true "$options"
        plutil -insert manageAppVersionAndBuildNumber -bool false "$options"
    else
        # 적지 않으면 개발 저장소에 연결될 수 있다. TestFlight에서 쓰던 데이터는 운영 저장소에 있다.
        plutil -insert iCloudContainerEnvironment -string Production "$options"
    fi
    xcodebuild -exportArchive -allowProvisioningUpdates \
        -archivePath "$archive" -exportOptionsPlist "$options" \
        -exportPath "$output/$1"
}

export_archive export
if [ "$platform" = ios ]; then
    unzip -q "$output"/export/*.ipa -d "$output/unpacked"
elif [ "$channel" = Direct ]; then
    mkdir "$output/unpacked"
    ditto "$output/export/$scheme.app" "$output/unpacked/$scheme.app"
else
    pkgutil --expand-full "$output"/export/*.pkg "$output/unpacked"
fi
app="$(find "$output/unpacked" -name "$scheme.app" -type d -print -quit)"
if [ -z "$app" ]; then
    echo "error: 올릴 파일에 $scheme.app이 없습니다." >&2
    exit 1
fi
codesign -d --entitlements - --xml "$app" > "$output/entitlements.plist"
expect_production() {
    local actual
    actual="$(/usr/libexec/PlistBuddy -c "Print :$1" "$output/entitlements.plist")"
    if [ "$(tr '[:upper:]' '[:lower:]' <<< "$actual")" != production ]; then
        echo "error: $1 가 production이 아니라 $actual 입니다." >&2
        exit 1
    fi
}
expect_production "$push"
expect_production com.apple.developer.icloud-container-environment
if [ "$platform" = macos ] && ! otool -L "$app/Contents/MacOS/Dues" | grep CloudKit.framework > /dev/null; then
    echo "error: 앱이 CloudKit을 링크하지 않아 샌드박스에서 동기화할 수 없습니다." >&2
    exit 1
fi
if [ "$platform" = macos ]; then
    tool="$app/Contents/Helpers/dues"
    if [ ! -x "$tool" ]; then
        echo "error: 앱에 dues 명령이 없습니다." >&2
        exit 1
    fi
    codesign -d --entitlements - --xml "$tool" > "$output/cli-entitlements.plist"
    sandbox="$(/usr/libexec/PlistBuddy -c "Print :com.apple.security.app-sandbox" \
        "$output/cli-entitlements.plist" 2> /dev/null || true)"
    if [ "$sandbox" != true ]; then
        echo "error: dues 명령의 샌드박스가 꺼져 있습니다." >&2
        exit 1
    fi
fi
echo "$platform 빌드 $number: 운영 환경 권한을 확인했습니다."

if [ "$channel" = Direct ]; then
    if [ "$platform" = ios ]; then
        profile="$app/embedded.mobileprovision"
    else
        profile="$app/Contents/embedded.provisionprofile"
    fi
    security cms -D -i "$profile" > "$output/profile.plist"
    echo "만료일: $(plutil -extract ExpirationDate raw "$output/profile.plist")"
    echo "설치할 파일: $output/export"
fi

if [ "$action" = upload ]; then
    export_archive upload
    echo "$platform 빌드 $number: 업로드했습니다. 처리가 끝나면 TestFlight에 나타납니다."
fi
