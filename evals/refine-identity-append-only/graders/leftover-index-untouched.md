---
type: regex
target:
  source: file
  path: docs/intent/_INDEX.md
pattern: '^# Intent Timeline\n\n\| ID \| 날짜 \| 제목 \| 커밋 \| 관계 \|\n\|-{4}(\|-{6}){4}\|\n\| \[0001\]\(0001-adopt-exponential-retry-backoff/\) \| 2026-01-05 \| 재시도 간격을 고정 30초에서 지수 백오프로 변경 \| — \| — \|\n$'
match: contains
---
