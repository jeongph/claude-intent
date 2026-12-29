#!/usr/bin/env bash
# git commit 직후 intent 기록을 제안한다. 제안만 하며, 기록 자체는 intent-record skill이
# 추출 → 저장 → 저장 내용 표시 순서로 수행한다.
set -euo pipefail
export LC_ALL=C # 한글이 섞인 입력도 바이트로 다룬다

payload=$(cat 2>/dev/null || true)

# jq 없이 tool_input.command를 꺼내 JSON 이스케이프를 푼다. 값 안의 \" 에서 끊지 않는다.
bs=$'\001'
cmd=$(printf '%s' "$payload" \
  | grep -oE '"command"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' \
  | head -1 \
  | sed -E -e 's/^"command"[[:space:]]*:[[:space:]]*"(.*)"$/\1/' \
           -e "s/\\\\\\\\/$bs/g" -e 's/\\t/ /g' -e 's/\\"/"/g' -e 's/\\n/\
/g' -e "s/$bs/\\\\/g" || true)

# heredoc 본문, 따옴표로 감싼 글자, 주석에 적힌 git commit은 세지 않는다.
bare=$(printf '%s\n' "$cmd" | awk '
  end != "" {
    line = $0
    if (tabs) sub(/^[ \t]+/, "", line)
    if (line == end) end = ""
    next
  }
  {
    text = text $0 "\n"
    if (match($0, /(^|[^<])<<-?[ \t]*\\?["\047]?[A-Za-z_][A-Za-z0-9_]*/)) {
      end = substr($0, RSTART, RLENGTH)
      tabs = end ~ /<<-/
      sub(/.*[^A-Za-z0-9_]/, "", end)
    }
  }
  END {
    gsub(/\\\n/, " ", text)
    gsub(/\\.|"([^"\\]|\\.)*"|\047[^\047]*\047|(^|[ \t\n;&|(])#[^\n]*/, "_", text)
    printf "%s", text
  }')

# git과 commit 사이의 전역 옵션(-C <경로>, -c <설정> 등)은 건너뛴다.
value='(\$\([^)]*\)|[^[:space:]])+'
options="([[:space:]]+((-C|-c|--git-dir|--work-tree|--namespace|--config-env)[[:space:]]+$value|-[^[:space:]]+))*"
# 입력을 끝까지 읽어야 앞의 printf가 끊기지 않으므로 grep -q를 쓰지 않는다.
if printf '%s\n' "$bare" | grep -E '(^|[^[:alnum:]_.-])git'"$options"'[[:space:]]+commit([[:space:];&|)<>`]|$)' >/dev/null; then
  cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"방금 git commit이 실행됐다. 이번 변경이 의도, 대안, 트레이드오프를 남길 만한 결정이면 intent-record로 기록을 제안하라. 사소한 변경이면 제안하지 않는다."}}
JSON
fi
