#!/bin/bash
# 다른 스크립트가 `source scripts/icloud-settings.sh <엔타이틀먼트 파일>`로 읽는다.
# Local.xcconfig를 읽어 team과 icloud_settings를 채운다.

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
sed "s/@CONTAINER@/$container/" "App/Config/$1" > "build/$1"
# shellcheck disable=SC2034
icloud_settings=(
    -allowProvisioningUpdates
    DUES_SIGN_STYLE=Automatic "DUES_SIGN_IDENTITY=Apple Development"
    "DUES_ACTIVE_TEAM=$team" "DUES_ACTIVE_CONTAINER=$container"
    "DUES_ENTITLEMENTS=$PWD/build/$1"
)
