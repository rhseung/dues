#!/bin/sh
# 사용법: gen-registry.sh <훑을 폴더> <프로토콜> <목록 이름>
# 폴더에서 `struct 이름: 프로토콜`을 찾아 모두 담은 목록을 표준 출력에 쓴다.
set -eu

types=$(find "$1" -name '*.swift' -exec \
    sed -nE "s/^struct ([A-Za-z0-9]+): ${2} .*/\1/p" {} + | LC_ALL=C sort)
[ -n "$types" ] || { echo "$1에 ${2}이 없습니다." >&2; exit 1; }

echo "// scripts/gen-registry.sh가 만든 파일. 직접 고치지 않는다."
echo "enum $3 {"
echo "    static let all: [any $2] = ["
for type in $types; do echo "        $type(),"; done
echo "    ]"
echo "}"
