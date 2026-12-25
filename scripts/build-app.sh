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
    if [ "$platform" = ios ]; then
        destination='generic/platform=iOS' products="$configuration-iphoneos"
    fi
    source scripts/icloud-settings.sh "$entitlements"
    settings=("${icloud_settings[@]}")
fi

xcodebuild build -quiet \
    -project App/Dues.xcodeproj -scheme "$scheme" -configuration "$configuration" \
    -destination "$destination" -derivedDataPath build/DerivedData \
    ${settings[@]+"${settings[@]}"}
echo "build/DerivedData/Build/Products/$products/$scheme.app"
