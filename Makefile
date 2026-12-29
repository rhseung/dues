PREFIX ?= $(HOME)/.local
APPLICATIONS ?= /Applications
SWIFT_PATHS = Package.swift Sources Tests App
ICLOUD_FLAG = $(if $(filter 1,$(ICLOUD)),icloud)
PLATFORMS ?= ios macos
MCP_TOOLS = Sources/DuesCLI/MCP/Generated/MCPTools.swift
GENERATE_MCP_TOOLS = scripts/gen-registry.sh Sources/DuesCLI/MCP/Tools MCPTool MCPTools
INSTALLED_APP = $(APPLICATIONS)/Dues.app

.PHONY: setup format generate check-generated lint test app ios testflight direct check install install-cli

setup:
	git config core.hooksPath .githooks
	mise install

format:
	swift format --in-place --recursive --parallel $(SWIFT_PATHS)

# 폴더의 파일을 훑어 목록을 만든다. 파일을 넣거나 지운 뒤에 돌린다.
# 실패했을 때 목록이 빈 파일로 바뀌지 않게 다 만든 뒤에 옮긴다.
generate:
	mkdir -p $(dir $(MCP_TOOLS)) build
	$(GENERATE_MCP_TOOLS) > build/MCPTools.swift
	mv build/MCPTools.swift $(MCP_TOOLS)

check-generated:
	@mkdir -p build
	@$(GENERATE_MCP_TOOLS) > build/MCPTools.swift
	@diff -u $(MCP_TOOLS) build/MCPTools.swift || { echo "make generate를 돌리고 커밋하세요."; exit 1; }

lint:
	swift format lint --strict --recursive --parallel $(SWIFT_PATHS)
	mise exec -- swiftlint lint --strict --quiet

test:
	swift test

app:
	scripts/build-app.sh macos Debug

ios:
	scripts/build-app.sh ios Debug $(ICLOUD_FLAG)

# UPLOAD=1이 없으면 올릴 파일만 만들고 확인한다. 하나만 올리려면 PLATFORMS=macos처럼 적는다.
testflight:
	set -e; for platform in $(PLATFORMS); do \
		scripts/distribute.sh $$platform $(if $(filter 1,$(UPLOAD)),upload,export); \
	done

# TestFlight의 90일 제한 없이 쓸 앱을 만든다. 설치하지는 않는다.
direct:
	set -e; for platform in $(PLATFORMS); do scripts/distribute.sh $$platform direct; done

check: check-generated lint test app ios

# dues는 앱에 든 것을 링크한다. 복사하면 앱만 업데이트됐을 때 예전 CLI가 새 저장소를 연다.
# 이전 앱은 지우지 않고 휴지통으로 옮긴다. 덮어쓰기만 하면 새 버전에서 빠진 파일이 남아 서명이 깨진다.
install:
	scripts/build-app.sh macos Release $(ICLOUD_FLAG)
	if [ -d "$(INSTALLED_APP)" ]; then /usr/bin/trash "$(INSTALLED_APP)"; fi
	ditto build/DerivedData/Build/Products/Release/Dues.app "$(INSTALLED_APP)"
	install -d "$(PREFIX)/bin"
	ln -sfn "$(INSTALLED_APP)/Contents/Helpers/dues" "$(PREFIX)/bin/dues"
	rm -rf "$(PREFIX)/bin/Dues_DuesData.bundle" "$(PREFIX)/bin/Dues_DuesCLIText.bundle"
	@echo "Dues.app: $(APPLICATIONS)  dues: $(PREFIX)/bin"

# 앱 없이 CLI만 쓰는 사람을 위한 것이다.
# dues는 서비스 목록과 문구가 든 번들을 실행 파일 옆에서 찾는다. 없으면 실행하다 멈춘다.
install-cli:
	swift build -c release --product dues
	install -d "$(PREFIX)/bin"
	rm -f "$(PREFIX)/bin/dues"
	install -m 755 "$$(swift build -c release --show-bin-path)/dues" "$(PREFIX)/bin/dues"
	for bundle in Dues_DuesData Dues_DuesCLIText; do \
		ditto "$$(swift build -c release --show-bin-path)/$$bundle.bundle" "$(PREFIX)/bin/$$bundle.bundle"; \
	done
