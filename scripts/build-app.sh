#!/bin/bash
# 사용법: scripts/build-app.sh <Debug|Release> [icloud]
set -euo pipefail
cd "$(dirname "$0")/.."

configuration="$1"
settings=()

if [ "${2:-}" = icloud ]; then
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
    # 엔타이틀먼트에 빌드 변수를 쓰면 자동 서명이 컨테이너가 빠진 프로파일을 만든다. 이름을 직접 적어 넘긴다.
    mkdir -p build
    sed "s/@CONTAINER@/$container/" App/Config/ICloud.entitlements > build/ICloud.entitlements
    settings=(
        -allowProvisioningUpdates
        DUES_SIGN_STYLE=Automatic "DUES_SIGN_IDENTITY=Apple Development"
        "DUES_ACTIVE_TEAM=$team" "DUES_ACTIVE_CONTAINER=$container"
        "DUES_ENTITLEMENTS=$PWD/build/ICloud.entitlements"
    )
fi

xcodebuild build -quiet \
    -project App/Dues.xcodeproj -scheme Dues -configuration "$configuration" \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData \
    ${settings[@]+"${settings[@]}"}
echo "build/DerivedData/Build/Products/$configuration/Dues.app"
