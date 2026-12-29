# 명령줄과 MCP

Mac 앱의 설정 > 일반 > 명령줄 도구에서 설치를 누르면 `~/.local/bin/dues`가 생깁니다. 앱에 든 `dues`를 가리키는
링크라서 앱을 업데이트하면 함께 업데이트됩니다. `~/.local/bin`이 PATH에 없으면 zsh에서는 이렇게 추가합니다.

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
```

```bash
dues upcoming --days 7
dues add --name Netflix --amount 17000 --start 2026-12-09
dues import 구독.csv --dry-run
```

`dues import`는 구글 시트 등에서 내보낸 CSV, App Store 구독 화면을 찍은 이미지를 읽습니다. 모든 명령은
`--json`을 받습니다.

해지할 날을 정해 두려면 `dues update <id> --planned-cancel 2027-01-08`처럼 적습니다. 앱이 그 전에 알려 주고,
결제는 `dues status <id> canceled`로 해지할 때까지 이어집니다.

Claude Code에는 이렇게 연결합니다.

```bash
claude mcp add dues -- ~/.local/bin/dues mcp
```

도움말과 표 형식의 출력은 시스템 언어(한국어, 영어)를 따릅니다. 다른 언어로 보려면 `DUES_LANGUAGE=en dues list`처럼
적습니다. `--json` 출력과 MCP의 문구는 언어와 상관없이 같습니다.

데이터를 어디에 저장하고 무엇을 밖으로 보내는지는 [개인정보 처리방침](privacy.md)에 있습니다.
