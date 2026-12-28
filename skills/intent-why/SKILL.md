---
name: intent-why
description: Use when the user wants to find the intent behind code, search past decisions, or trace the "why" of a file/function/keyword/commit. 사용자가 한국어로 "이 코드 왜 이래?", "왜 이렇게 됐지?", "intent why", "이전 결정 찾아", "이 파일 의도", "src/X 왜 도입?", "이거 왜 만든거야", "결정 검색", "사이클 찾아"라고 하거나, 영어로 "why this code?", "intent why", "why was X introduced?", "find decision about Y"라고 할 때. Searches the frontmatter and body of docs/intent/ decisions to find relevant cycles, follows supersedes/refines chains, displays results without modifying anything. Read-only.
---

# Intent Why

코드, 키워드, 커밋, ID로 과거 결정을 역추적합니다. **읽기 전용이며, 절대 저장하거나 수정하지 않습니다.**

비유: `git blame`의 의도 레이어 버전. 누가 썼는지가 아니라 **왜 그렇게 결정했는지**.

## 입력 종류 (자동 분류)

사용자 입력을 보고 4가지 검색 방식 중 하나로 분류:

### 1. 파일 경로 검색
- 트리거: `src/retry.ts`, `auth/middleware.go` 같은 경로 형태
- 입력 예: "src/retry.ts 왜?", "auth 왜 이렇게 됐어"
- 검색: frontmatter `files` 필드 매칭. 본문에만 나오는 경로는 "본문에서 언급"으로 구분

### 2. 키워드 검색
- 트리거: 자연어 키워드
- 입력 예: "재시도 백오프 왜 도입?", "JWT 왜 골랐는지"
- 검색: `title`, 본문 `## Intent`, `## Alternatives` grep

### 3. 커밋 hash 검색
- 트리거: 7-40자리 hex 문자열
- 입력 예: "a1b2c3d 왜?", "이 커밋 의도"
- 검색: frontmatter `commits` 필드 매칭

### 4. ID 직접
- 트리거: `#0042`, `#42`, `0042`
- 입력 예: "#0042", "#0042 자세히"
- 동작: `docs/intent/0042-*/decision.md` 직접 로드

**모호하면 사용자에게 확인.** 추측해서 진행하지 않음.

## 워크플로우

### 1. 사전 점검

```bash
ls docs/intent/ 2>/dev/null | grep -E '^[0-9]{4}-'
```

- 결과가 없으면 "기록된 사이클이 없음. `intent-record`로 첫 사이클부터 만드세요." 알림 후 종료. **추측과 환각 금지.**
- 있으면 다음 단계. 결과의 줄 수가 현재 사이클 수다.
- `_INDEX.md`나 `INDEX.md`가 남아 있어도 읽거나, 고치거나, 지우지 않는다. 예전 버전이 만든 목차라 최신이 아니다.

### 2. 검색 실행

#### 파일 경로
```bash
grep -lF "<file-path>" docs/intent/*/decision.md
```

찾은 결정마다 frontmatter의 `files`에 그 경로가 있는지 확인한다. 본문에만 나오면 "본문에서 언급"이라고 구분해 보여 준다.

#### 키워드
```bash
# 한국어와 영어 모두. 대소문자 무시.
grep -rli "<keyword>" docs/intent/*/decision.md
```

#### 커밋 hash
```bash
# 7자리 prefix 매칭
grep -l "<short-sha>" docs/intent/*/decision.md
```

#### ID
```bash
ls -d docs/intent/<NNNN>-*/  # 정확히 1개여야 정상
```

2개 이상이면 여러 브랜치가 같은 번호를 쓴 것이다. 모두 보여 주고 번호가 겹쳤다고 알린다.

### 3. 관계 체인 추적

매칭된 각 결정 frontmatter에서:

- **`supersedes: [<id>, ...]`** → 그 옛 결정들도 함께 표시 (역사적 맥락. 한 단계만 추적, 깊이 제한)
- **`superseded_by: <id>`** → 이 결정이 이미 뒤집혔으면 새 결정 안내 ("⚠️ #0042가 이걸 뒤집음")
- **`refines: [<id>, ...]`** → 정교화 관계 한 줄로 표시
- **`refined_by: [<id>, ...]`** → "→ #NNNN에서 정교화됨" 표시 (결정은 여전히 유효)
- **`retracts: [<id>, ...]`** → 이 결정이 무엇을 철회했는지 한 줄로 표시
- **`retracted_by: <id>`** → **⚠️ 경고 필수**: "⚠️ #NNNN에서 철회됨 — 이 결정은 무효" (superseded 경고와 동일 패턴)

**뒷링크 보완**: backward 필드(`superseded_by`/`refined_by`/`retracted_by`)는 없거나, 비어 있거나, 갱신이 빠졌을 수 있다. 매칭된 결정마다 다른 결정의 forward 필드를 역스캔하고, 빠진 관계가 나오면 backward 필드에 적힌 것과 똑같이 표시한다:

```bash
# 한 줄 목록과 여러 줄 목록을 모두 찾는다(따옴표, 주석, 공백이 있거나 목록이 다음 줄에서 시작해도 찾는다).
# 여러 줄 목록이면 파일을 열어 어느 필드의 값인지 확인한다.
grep -nE "^[\"']?(supersedes|refines|retracts)[\"']?[[:space:]]*:.*<id>|^[[:space:]]*(-[[:space:]]*|[[][[:space:]]*)?([0-9\"',[:space:]]+,[[:space:]]*)?[\"']?<id>[\"']?[[:space:]]*([],#].*)?$" docs/intent/*/decision.md
```

**겹친 번호**: 관계를 표시하기 전에 매칭된 결정의 번호와 관계가 가리키는 번호가 겹치는지 확인한다:

```bash
ls docs/intent/ 2>/dev/null | grep -oE '^[0-9]{4}' | sort | uniq -d
```

겹치면 겹쳤다고 알린다. 관계는 새 기록(forward 필드를 가진 쪽)에서 옛 기록(backward 필드를 가진 쪽)으로 이어지는데, 번호가 겹치면 번호만으로는 상대가 어느 기록인지 알 수 없다. 어느 쪽에서 조회했든, 관계를 어떻게 찾았든, 새 기록마다 아래 순서로 옛 기록을 정한다. 관계 종류(`supersedes`, `refines`, `retracts`)마다 따로 정하고, 한 종류에서 정한 결과를 다른 종류에 쓰지 않는다.

1. 옛 번호가 겹치지 않으면 그 번호의 기록이 옛 기록이다.
2. 새 기록의 본문에 `대상: #<옛 번호> <제목>`이 있고(정교화와 철회 기록에 적는다) 그 제목이 옛 번호를 쓰는 기록 가운데 하나와만 맞으면, 그 기록이 옛 기록이다.
3. 옛 번호만 겹치면, 같은 종류의 backward 필드에 새 번호가 적힌 기록이 옛 기록이다.
4. 두 번호가 모두 겹치면, 같은 종류에서 2로 정해진 새 기록과 옛 기록을 빼고, 그 종류의 forward 필드와 backward 필드로 서로를 가리키는 두 기록이 한 쌍만 남을 때 그 둘을 잇는다.
5. 여기까지 정해지지 않으면 불분명하다.

표시는 이렇게 한다:

- 상대가 정해지면 상대의 디렉토리 이름을 함께 적고, 그 기록에만 관계와 경고를 표시한다. 번호가 같은 다른 기록에는 표시하지 않는다.
- 상대가 불분명하면 "#0021이 #0020을 철회했지만 #0020이 두 개라 어느 쪽인지 불분명"처럼 알리고, 후보에 "철회됨", "뒤집음" 같은 경고를 붙이지 않는다.
- 기록 자신의 backward 필드에 적힌 관계와 경고는 위 결과와 상관없이 항상 표시한다. 상대가 불분명하면 불분명하다고 적고, 새 기록 본문의 대상과 어긋나면 어긋난다고 적는다.

체인 깊이는 **1단계만**. 2단계 이상은 사용자가 명시적으로 요청 시.

### 4. 출력 형식

#### 결과 0건
```
"<query>" 매칭되는 사이클 없음

확인:
  - docs/intent/ (현재 N개 사이클)
  - 다른 키워드/파일로 재검색
```

추측해서 빈 결과를 채우지 말 것.

#### 결과 1건 이상 (`date` 역순)

```
<query> 관련 사이클 N개

#0042 (2026-04-29) 재시도 백오프 도입
  Intent: 재시도가 외부 API에 과부하
  Chosen: exponential-backoff
  Trade-offs: p99 latency 증가 (알람 임계 조정 필요)
  Assumptions:
    - 외부 API rate limit ~100rps
    - tail latency p99 < 500ms
  Supersedes: #0019
  Files: src/retry.ts, src/retry.test.ts
  → docs/intent/0042-add-retry-backoff/

#0019 (2026-03-15) 고정 30초 재시도 ⚠️ #0042가 뒤집음
  Intent: 단순한 재시도 로직 필요
  Chosen: fixed-30s-x5
  → docs/intent/0019-fixed-retry/
```

정교화와 철회 관계 표시 예:

```
#0042 (2026-04-29) 재시도 백오프 도입
  ...
  → #0045에서 정교화됨 (결정은 여전히 유효)

#0031 (2026-04-01) 응답 캐시 도입 ⚠️ #0044에서 철회됨 — 이 결정은 무효
  Intent: 응답 지연 감소
  철회 이유: 캐시 대상 API가 제품에서 제거됨 (#0044 참고)
  → docs/intent/0031-add-response-cache/
```

상세 내용(전체 본문, transcript.md)이 필요하면 사용자가 추가 요청 (`#0042 본문`, `#0042 transcript`).

### 5. 다음 행동 제안 (선택)

매칭이 있으면 마지막에 한 줄 안내:

```
관련 작업하려면:
  - 새 결정 추가: "이번 사이클 정리해줘" → intent-record
  - 이 결정 뒤집기: "#0042 뒤집는 작업 시작할게" → intent-record (supersedes)
  - 이 결정 정교화: "#0042에 근거 보강해줘" → intent-refine
  - 이 결정 철회: "#0042 없던 걸로 기록해줘" → intent-retract
```

매칭 0건이면 안내 생략.

## 비범위

이 스킬은 다음을 **하지 않습니다**:

- 결정 작성과 수정 (= `intent-record` / `intent-refine` / `intent-retract` 영역)
- 코드 직접 분석과 실행 (= 일반 코드 리딩)
- 의도와 코드의 어긋남 검증 (= 미래 `intent-verify`)
- 임베딩·의미 검색 (= MVP 범위 밖, frontmatter+grep만)

## 함정

1. **저장된 사이클이 0개면 0건 결과가 정상이다.** 빈 결과를 채우려고 LLM이 만들어내지 말 것.
2. **체인 무한 루프**: supersedes 체인에서 A→B→A 같은 순환이 있으면 1단계에서 멈추고 사용자에게 알림.
3. **부분 매칭의 노이즈**: 너무 일반적인 키워드("api", "fix")는 매칭이 폭발할 수 있음. 5건을 초과하면 사용자에게 더 구체적인 키워드 요청.
