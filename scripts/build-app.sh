#!/bin/bash
# 사용법: scripts/build-app.sh <macos|ios> <Debug|Release> [icloud]
# ios는 시뮬레이터용으로, icloud를 붙이면 실제 기기용으로 빌드한다.
set -euo pipefail
cd "$(dirname "$0")/.."

platform="$1"
configuration="$2"
settings=()

case "$platform" in
macos)
    scheme=Dues destination='platform=macOS,arch=arm64'
    entitlements=ICloud.entitlements products="$configuration"
    ;;
ios)
    scheme=DuesMobile destination='generic/platform=iOS Simulator'
    entitlements=Mobile-ICloud.entitlements products="$configuration-iphonesimulator"
    ;;
*)
    echo "error: macos나 ios를 적으세요." >&2
    exit 1
    ;;
esac

if [ "${3:-}" = icloud ]; then
    local_config=App/Config/Local.xcconfig
    if [ ! -f "$local_config" ]; then
        echo "error: $local_config 가 없습니다. Local.example.xcconfig를 복사해 채우세요." >&2
        exit 1
    fi
    value() { sed -n "s/^ *$1 *= *//p" "$local_config" | tail -1; }
    team="$(value DUES_TEAM_ID)"
    container="$(value DUES_ICLOUD_CONTAINER)"
    if [ -z "$team" ] || [ -z "$container" ]; then
        echo "error: $local_config 에 DUES_TEAM_ID와 DUES_ICLOUD_CONTAINER가 필요합니다." >&2
        exit 1
    fi
    if [ "$platform" = ios ]; then
        destination='generic/platform=iOS' products="$configuration-iphoneos"
    fi
    # 엔타이틀먼트에 빌드 변수를 쓰면 자동 서명이 컨테이너가 빠진 프로파일을 만든다. 이름을 직접 적어 넘긴다.
    mkdir -p build
    sed "s/@CONTAINER@/$container/" "App/Config/$entitlements" > "build/$entitlements"
    settings=(
        -allowProvisioningUpdates
        DUES_SIGN_STYLE=Automatic "DUES_SIGN_IDENTITY=Apple Development"
        "DUES_ACTIVE_TEAM=$team" "DUES_ACTIVE_CONTAINER=$container"
        "DUES_ENTITLEMENTS=$PWD/build/$entitlements"
    )
fi

xcodebuild build -quiet \
    -project App/Dues.xcodeproj -scheme "$scheme" -configuration "$configuration" \
    -destination "$destination" -derivedDataPath build/DerivedData \
    ${settings[@]+"${settings[@]}"}
echo "build/DerivedData/Build/Products/$products/$scheme.app"
