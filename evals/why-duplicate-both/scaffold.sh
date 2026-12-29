#!/usr/bin/env bash
# 번호 0020과 0021이 모두 겹친 저장소를 만든다. 한 브랜치는 0020을 정교화했고 다른 브랜치는 대체했다.
# - 0021-document-retry-limit은 본문의 "대상:" 줄로 재시도 기록을 가리킨다.
# - 0021-move-retry-to-queue는 본문에 대상이 없지만, supersedes와 superseded_by로 서로를 가리키는 쌍이 하나뿐이다.
set -euo pipefail

git init -q
git config user.name "Test User"
git config user.email "test@example.com"

# <디렉토리> <제목> <날짜> <superseded_by> <refined_by> <supersedes> <refines> <본문>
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
supersedes: $6
superseded_by: $4
refines: $7
refined_by: $5
retracts: []
retracted_by: null
assumptions: []
---

## Intent
$8

## Source
[transcript.md](transcript.md)
EOF
  printf '# Cycle %s — Transcript\n\n## User\n%s\n' "${1%%-*}" "$2" > "docs/intent/$1/transcript.md"
}

record 0020-add-retry-backoff "재시도에 지수 백오프 도입" 2026-02-02 0021 "[0021]" "[]" "[]" "외부 API 재시도 간격을 시도마다 두 배로 늘린다."
record 0020-cache-user-profile "사용자 프로필을 5분 동안 캐시" 2026-02-03 null "[]" "[]" "[]" "프로필 조회가 잦아 5분 동안 캐시한다."
record 0021-document-retry-limit "호출 제한 근거 보강" 2026-02-10 null "[]" "[]" "[0020]" "초당 호출 제한을 근거로 남긴다.

## Refinement
- 대상: #0020 재시도에 지수 백오프 도입
- 추가된 근거: 외부 API 문서에 초당 10회 제한이 있다"
record 0021-move-retry-to-queue "실패한 요청을 큐로 옮김" 2026-02-12 null "[]" "[0020]" "[]" "기다렸다가 다시 부르는 대신 실패한 요청을 큐에 넣는다."

git add -A
git commit -qm "docs: 결정 기록 추가"
