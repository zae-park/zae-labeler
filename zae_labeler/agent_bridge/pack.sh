#!/usr/bin/env bash
# 에이전트 연결 도우미를 웹 앱과 함께 배포할 파일로 만듭니다(web/agent/ 아래, 빌드 산출물이라 git에 넣지 않음).
#   - zae-labeler-agent.tgz : npx로 실행하는 패키지 (Cursor, VS Code, Claude Code, Codex)
#   - zae-labeler.mcpb      : Claude Desktop 확장(열면 설치)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/../web/agent"
mkdir -p "$out"
rm -f "$out"/*.tgz "$out"/*.mcpb

# npm 패키지
tgz="$(cd "$here" && npm pack --silent --pack-destination "$out")"
mv "$out/$tgz" "$out/zae-labeler-agent.tgz"

# Claude Desktop 확장(.mcpb = zip)
tmp="$(mktemp -d)"
mkdir -p "$tmp/server"
cp "$here/mcpb/manifest.json" "$tmp/manifest.json"
cp "$here/bin/zae-labeler-agent.js" "$tmp/server/zae-labeler-agent.js"
(cd "$tmp" && python3 -c "
import zipfile, sys
with zipfile.ZipFile(sys.argv[1], 'w', zipfile.ZIP_DEFLATED) as z:
    z.write('manifest.json')
    z.write('server/zae-labeler-agent.js')
" "$out/zae-labeler.mcpb")
rm -rf "$tmp"
ls -l "$out"
