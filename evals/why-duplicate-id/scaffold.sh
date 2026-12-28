#!/usr/bin/env bash
# 번호 0020이 겹친 저장소를 만든다.
# - 0021은 0020을 철회했고, 재시도 기록의 retracted_by에 적혀 있어 어느 쪽인지 알 수 있다.
# - 0022는 0020을 정교화했지만 어느 기록의 refined_by에도 없고, 본문의 "대상:" 줄도 일부러 빼서 어느 쪽인지 알 수 없다.
set -euo pipefail

git init -q
git config user.name "Test User"
git config user.email "test@example.com"

# <디렉토리> <제목> <날짜> <retracted_by> <refines> <retracts> <의도>
record() {
  mkdir -p "docs/intent/$1"
  cat > "docs/intent/$1/decision.md" <<EOF
---
id: ${1%%-*}
title: "$2"
date: $3
author: claude
commits: []
files: []
supersedes: []
superseded_by: null
refines: $5
refined_by: []
retracts: $6
retracted_by: $4
assumptions: []
---

## Intent
$7

## Source
[transcript.md](transcript.md)
EOF
  printf '# Cycle %s — Transcript\n\n## User\n%s\n' "${1%%-*}" "$7" > "docs/intent/$1/transcript.md"
}

record 0020-add-retry-backoff "재시도에 지수 백오프 도입" 2026-02-02 0021 "[]" "[]" "외부 API 재시도 간격을 시도마다 두 배로 늘린다."
record 0020-cache-user-profile "사용자 프로필을 5분 동안 캐시" 2026-02-03 null "[]" "[]" "프로필 조회가 잦아 5분 동안 캐시한다."
record 0021-drop-retry-backoff "재시도 백오프 철회" 2026-02-10 null "[]" "[0020]" "외부 API를 쓰지 않게 되어 재시도 백오프를 없던 일로 한다."
record 0022-document-measured-latency "측정한 지연 시간 보강" 2026-02-12 null "[0020]" "[]" "앞서 정한 값의 근거로 측정한 지연 시간을 남긴다."

git add -A
git commit -qm "docs: 결정 기록 추가"
