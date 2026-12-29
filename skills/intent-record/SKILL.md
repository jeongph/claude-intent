---
name: intent-record
description: >-
  Use when the user wants to record/save the current work cycle's intent, decisions, and trade-offs into docs/intent/. 사용자가 한국어로 "이번 사이클 정리해줘", "기록해줘", "intent record", "사이클 저장", "방금 한 거 의도 저장", "오늘 작업 의도 기록", "이거 의도 남겨", "사이클 마무리" 같은 말을 하거나, 영어로 "record this cycle", "save the intent", "log the decision", "intent record"라고 할 때. 구분: 이미 기록된 결정에 근거나 가정을 보강만 하는 건 intent-refine, 기록된 결정을 대체 없이 무효화하는 건 intent-retract 영역. 기존 결정을 뒤집고 대체하는 기록(supersedes)은 이 스킬 영역이다.
---

# Intent Record

현재 작업 사이클의 **의도, 대안, 트레이드오프, 가정**(Intent, Alternatives, Trade-offs, Assumptions)을 추출해 `docs/intent/<NNNN>-<slug>/`에 저장합니다.

비유: `git commit`의 의도 레이어 버전.

## 저장 방식

기록을 요청받으면 **1~8단계를 이어서 수행해 저장한 뒤 보고한다.** 범위, 제목, slug는 스스로 정하고, 대화에 드러나지 않은 항목은 비워 둔다. 무엇을 정했고 무엇을 비우거나 가렸는지는 8단계 보고에 적는다.

| 조건 | 동작 |
|---|---|
| 기본 | 끝까지 진행해 저장하고 8단계 보고로 마친다 |
| 사용자 요청에 "검수", "초안 먼저", "확인하고 저장", "review first"가 있다. 또는 프로젝트 지침 파일(`CLAUDE.md`, `AGENTS.md`)이 저장 전 검수를 요구한다 | **검수 모드**: 5단계에서 초안을 전체 표시하고 승인을 받은 뒤 저장한다. 수정 요청은 반영하고, 거절하면 저장하지 않는다 |
| [예외 처리](#예외-처리)에 해당한다 | 그 절에 따라 알리거나 입력을 요청한다 |

기록의 정직성은 세 가지로 지킨다. 대화에 없는 내용을 쓰지 않는다(3·5단계). 원문 발췌를 함께 남긴다(7단계). 저장한 파일 경로와 비운·가린 항목을 보고한다(8단계).

## 워크플로우

### 1. 사이클 경계 결정

사용자가 범위를 말했으면 그 범위를 쓴다. 말하지 않았으면 이 대화에서 다룬 변경을 범위로 삼는다. 대화만으로 범위가 서지 않으면 **마지막 push 이후 ~ 현재 HEAD**와 미커밋 변경을 쓰고, push 이력이 없으면 **마지막 commit ~ 현재 변경사항**을 쓴다.

```bash
git log --oneline -10
git -c core.quotepath=false status --porcelain -uall
git -c core.quotepath=false diff HEAD --stat
git -c core.quotepath=false diff HEAD
```

`git diff HEAD`에는 아직 `git add`하지 않은 새 파일이 나오지 않는다. 새 파일은 `git status`에서 `??`로 나온 줄로 확인하고, 필요하면 파일을 열어 내용을 본다. 커밋이 하나도 없는 저장소에서는 `git log`와 `git diff HEAD`가 실패하므로 `git status`만 쓴다.

정한 범위는 8단계 보고에 적는다.

### 2. 다음 ID 결정

```bash
ls docs/intent/ 2>/dev/null | grep -oE '^[0-9]{4}' | sort -n | tail -1
```

- 결과가 없으면 `0001`
- 결과가 있으면 `(max + 1)`, 4자리 zero-padding
- `docs/intent/` 디렉토리 자체가 없으면 생성

이미 겹친 번호가 있는지도 확인한다. 여러 브랜치가 저마다 다음 번호를 고르면 같은 번호가 되는데, 디렉토리 이름이 달라 병합할 때 git 충돌이 나지 않는다.

```bash
ls docs/intent/ 2>/dev/null | grep -oE '^[0-9]{4}' | sort | uniq -d
```

겹친 번호가 나왔을 때만 어떤 기록인지 확인한다.

```bash
ls -d docs/intent/<겹친 번호>-*/
```

결과가 있어도 기록은 그대로 진행하고, 겹친 번호와 디렉토리를 8단계 보고에 적는다. 스킬이 번호를 옮기지는 않는다. 어느 쪽을 옮길지, 그 번호를 가리키는 관계 필드와 본문의 번호를 어떻게 고칠지는 사용자가 정한다.

### 3. 의도 추출

현재 대화 컨텍스트에서 다음을 뽑습니다. **대화나 git 변경에서 근거를 짚을 수 있는 내용만 적는다.** 근거가 없는 항목은 비워 둔다. frontmatter 리스트는 `[]`, 본문 절은 "대화에 드러나지 않음"으로 둔다. 비운 항목은 8단계 보고에 적는다.

| 필드 | 의미 | 추출 단서 |
|---|---|---|
| `intent` | 무엇을 하려 했는가 (한 문장) | "X가 필요해서", "Y가 문제라서" 발화 |
| `alternatives` | 검토한 대안들 (각 한 줄 평가) | "A 대신 B는?", "C도 가능하긴 한데" 발화 |
| `chosen` | 선택한 대안 + 이유 1-2줄 | "이걸로 가자", "B가 나아 보임" 발화 |
| `trade-offs` | 받아들인 비용 | "이게 늘긴 하는데", "X는 포기" 발화 |
| `rejected` | 일찍 기각한 옵션 + 이유 | "그건 아니야 왜냐면" 발화 |
| `assumptions` | 결정이 의존하는 가정 | 대화에서 누군가 말한 가정만. 없으면 `[]` |
| `files` | 변경 파일 | 커밋한 파일은 `git -c core.quotepath=false show -m --first-parent --name-only --format= <commits에 적은 커밋들>`, 커밋하지 않은 파일은 1단계의 `git status` |
| `commits` | 관련 커밋 | `git log --since=<cycle-start>` |
| `title` | 결정 한 줄 요약 | `intent`를 한 줄로 줄인다 |

### 4. Slug 생성

영어 소문자 kebab-case, 4-6 단어, 의도 압축.

- 좋음: `add-retry-backoff`, `tighten-jitter-floor`, `migrate-auth-middleware`
- 나쁨: `feature`, `update-code`, `fix-bug`, `한글-슬러그`

후보가 여럿이면 의도를 가장 짧게 압축한 것을 쓴다.

### 5. decision.md 작성과 점검

```markdown
---
id: 0001
title: "..."
date: <YYYY-MM-DD>
author: "<프로젝트 지침이 정한 작성자 표기, 없으면 claude>"
commits: [...]
files: [...]
supersedes: []
superseded_by: null
refines: []
refined_by: []
retracts: []
retracted_by: null
assumptions:
  - "..."
---

## Intent
...

## Alternatives
- ...
- **... (선택)**: ...

## Trade-offs
- ...

## Rejected
...

## Source
[transcript.md](transcript.md)
```

저장 전에 초안의 문장을 하나씩 대화나 git 변경과 대조한다.

- 근거가 되는 발화나 변경을 짚을 수 있는 문장만 남긴다
- 선택하지 않은 대안은 대화에서 나온 평가 그대로 적는다
- `assumptions`에는 대화에서 누군가 말한 가정만 둔다
- [개인정보](#개인정보) 규칙에 해당하는 값이 남아 있지 않은지 확인한다

검수 모드면 이 단계에서 초안을 전체 표시하고 승인을 받는다([저장 방식](#저장-방식)).

### 6. 저장

```bash
mkdir -p docs/intent/<NNNN>-<slug>
```

두 파일 작성:

- `docs/intent/<NNNN>-<slug>/decision.md`: 5단계에서 점검한 내용
- `docs/intent/<NNNN>-<slug>/transcript.md`: raw 대화 발췌

### 7. transcript.md 작성 규칙

raw 대화의 핵심 부분을 Markdown으로 변환:

- user/assistant 메시지 본문은 **원문 그대로** (정제 X, 요약 X). 단, [개인정보](#개인정보)에 해당하는 값만 가린다
- 도구 호출은 한 줄 요약: `[Bash: git diff HEAD --stat]`, `[Read: src/retry.ts]`
- 도구 결과는 의미 있을 때만 짧게 인용 (`> 변경 파일 3개, +120 -45`)
- 시간순
- 시작/종료 시각을 제목 아래에 메타로 명시한다. 세션 ID는 프로젝트 지침이 요구할 때만 `**Range**` 위에 `**Session**: <id>` 줄로 넣는다([필드 규칙](#필드-규칙)):

```markdown
# Cycle 0001 — Transcript

**Range**: 2026-04-29 22:30 ~ 22:42

---

## User
재시도 정책 다시 봐야 할 것 같은데...

## Assistant
[Read: src/retry.ts]

현재 30초 고정 재시도가 5번 — 외부 API 입장에서 공격적임. 옵션 3가지...

## User
exponential-backoff로 가자

...
```

발화 본문이 매우 길면(수천 단어) 핵심 단락만 발췌하되 **잘라낸 부분 표시**(`[... 중간 생략 ...]`)를 명시한다. 통째로 미화하지 않는다.

### 8. 저장 보고

저장한 파일 경로와 요약만 보고한다. 사용자는 전문을 파일에서 읽는다.

```
사이클 #<NNNN> 저장 완료: <title>

  docs/intent/<NNNN>-<slug>/decision.md
  docs/intent/<NNNN>-<slug>/transcript.md

범위: <커밋 범위 또는 "미커밋 변경">
비워 둔 항목: <예: assumptions — 대화에 드러나지 않음>   # 없으면 이 줄 생략
가린 항목: <예: transcript의 토큰 1건>   # 없으면 이 줄 생략
겹친 번호: <예: 0042 (0042-add-retry-backoff, 0042-cache-user-profile)>   # 없으면 이 줄 생략

전문은 decision.md에서 확인할 수 있습니다. 고칠 곳이 있으면 말해 주세요. 커밋 전이면 이 기록을 바로 고칩니다.

다음 단계 (선택):
  - 다음 커밋 메시지 본문에 "Intent: <NNNN>" trailer 추가
  - 코드와 의도가 영구적으로 연결됨
```

보고에 들어가는 내용은 위 형식이 전부다. `decision.md`와 `transcript.md`의 본문은 보고에 넣지 않는다. 검수 모드도 같은 형식으로 보고한다(초안은 5단계에서 이미 보여 줬다). 사용자가 "전문 보여 줘"처럼 저장된 내용을 보여 달라고 하면 그때 `decision.md`를 읽어 보여 준다.

**자동으로 `git commit --amend`하거나 새 커밋을 만들지 마세요.** 사용자가 다음 커밋부터 수동으로 trailer를 추가한다.

## 저장 후 수정

사용자가 저장된 기록의 수정을 요청하면 그 기록이 커밋됐는지 확인한다.

```bash
git log --oneline -1 -- docs/intent/<NNNN>-<slug>/decision.md
```

| 결과 | 동작 |
|---|---|
| 커밋이 나오지 않는다 (아직 커밋되지 않음. 커밋이 없는 저장소라 실패할 때도 같다) | `decision.md`를 직접 고친다 |
| 커밋이 나온다 (커밋됨. 관계 필드가 바뀌어 `git status`에 나오는 기록도 여기에 든다) | 본문을 고치지 않는다. 보강은 `intent-refine`, 대체는 새 기록의 `supersedes`, 무효화는 `intent-retract`로 남긴다 |

## 관계 처리 (supersedes / refines)

사용자가 "이전 #0019 결정을 뒤집는 작업이다"라고 명시하면:

1. 새 사이클 frontmatter에 `supersedes: [0019]`
2. 옛 사이클 `docs/intent/0019-*/decision.md`의 frontmatter `superseded_by: <새 ID>`로 갱신. 번호가 겹쳐 두 개가 나오면 어느 결정인지 사용자에게 묻는다

`refines`를 기록할 때도 대칭으로 옛 결정의 `refined_by` 리스트에 새 ID를 append한다.

backward 필드(`superseded_by`/`refined_by`/`retracted_by`) 갱신은 append-only 원칙의 **통제된 예외 3종**이다. 옛 결정의 그 필드 한 개만 갱신하고(필드가 없으면 추가), 본문이나 다른 필드는 절대 건드리지 않는다.

기록된 결정의 정교화 전용 흐름은 `intent-refine`, 철회는 `intent-retract` 스킬이 담당한다.

## 개인정보

기록은 저장소에 커밋되어 다른 사람과 공유된다. `decision.md`와 `transcript.md` 모두 다음을 지킨다.

- 다음 값은 `[비공개 처리]`로 바꾼다. frontmatter 값 안에 들어가면 따옴표로 감싼다.
  - 비밀값: 토큰, 비밀번호, API 키, 인증서
  - 비공개 접속 정보: 내부 호스트 이름, 사설 IP, 로그인 계정과 자격 증명
  - 사람의 개인 식별 정보: 실명, 이메일 주소, 전화번호
- 파일 경로는 의미를 남겨 줄인다. 저장소 안 경로는 저장소 루트 기준 상대 경로로, 저장소 밖 경로는 홈 디렉토리 부분을 `~`로 적는다.
- 공개 서비스의 도메인, 라이브러리와 저장소 이름, 프로젝트 지침이 정한 `author` 값은 가리지 않는다. 그 밖의 원문은 고치지 않는다.
- 프로젝트 지침(`CLAUDE.md`, `AGENTS.md`)의 개인정보 규칙은 이 규칙에 더해 적용한다. 비밀값 가림은 완화하지 않는다.
- 가린 값이 있으면 8단계 보고의 `가린 항목`에 종류와 개수를 적는다(값 자체는 적지 않는다).

## 예외 처리

기록 자체가 성립하지 않는 경우다. 이때만 저장하지 않고 사용자에게 알리거나 묻는다.

- `git`이 초기화되지 않은 디렉토리: 사용자에게 알리고 종료한다. claude-intent는 git 위에서 동작한다.
- 변경사항 0건(1단계의 `git status`에도 새 파일이 없고 범위에 커밋도 없음): 사용자에게 "기록할 변경 없음"을 알리고 종료한다. **예외**: supersede 목적 기록(코드 변경 없이 기존 결정을 뒤집고 대체하는 결정)은 변경사항 0건을 허용하며, 이때 `commits`/`files`는 빈 리스트로 둔다.
- 대화 내 의도 추출 실패(`intent`를 한 문장으로 쓸 근거가 대화에 없음): 추측하지 않고 사용자에게 직접 입력을 요청한다.

## 데이터 형식

### 디렉토리
`docs/intent/<NNNN>-<slug>/`에 `decision.md`(정제본)와 `transcript.md`(대화 발췌)를 둔다. 목차 파일은 두지 않는다. 시간순은 디렉토리 번호가, 결정 사이의 관계는 각 `decision.md`의 frontmatter가 담는다. 0.6.0 이하가 만든 `docs/intent/_INDEX.md`나 `INDEX.md`가 남아 있어도 읽거나, 고치거나, 지우지 않는다.

### 필드 규칙
- **id**: 4자리 zero-padded. `docs/intent/` 디렉토리 번호의 최대값 + 1. 한 번 부여하면 변경하지 않는다. 겹친 번호를 사용자가 직접 옮길 때만 예외다.
- **slug**: 영어 소문자 kebab-case, 4-6 단어. 디렉토리명은 `<id>-<slug>`.
- 관계는 3종 대칭 구조다. forward는 새 결정에, backward는 옛 결정에 기록한다:

  | forward | backward | 의미 | 카디널리티 |
  |---|---|---|---|
  | `supersedes: []` | `superseded_by: null` | 뒤집고 대체 (새 방향 있음) | 옛 결정당 1회 |
  | `refines: []` | `refined_by: []` | 같은 방향 정교화 (옛 결정 여전히 유효) | 여러 번 가능 (리스트) |
  | `retracts: []` | `retracted_by: null` | 철회 (무효화, 대체 없음) | 옛 결정당 1회 |

- backward 필드 갱신은 append-only의 **통제된 예외 3종**이다. 새 결정이 관계를 맺으면 옛 결정의 그 필드만 갱신한다(필드가 없으면 추가).
- **assumptions**: 결정이 의존하는 가정. 구체적이고 측정 가능하게 적는다(예: "외부 API ~100rps"). 가정이 깨지면 결정을 재검토하는 신호다. 대화에 드러난 것만 적으며, 없으면 `[]`다.
- **author**: 기록을 작성한 주체. 프로젝트 지침이 작성자 표기를 정하면 그 값을 쓰고, 정하지 않았으면 `claude`다. git `user.name`은 쓰지 않는다. 기록을 커밋한 사람은 커밋 author로 남는다.
- **session** (선택): 기본으로 기록하지 않는다. 프로젝트 지침이 요구할 때만 Claude Code session ID(UUID)를 넣는다. 세션 ID는 기록을 만든 기기에서 원본 대화를 찾을 때만 쓸모가 있고, 공유 저장소에서는 다른 사람에게 의미가 없는 식별자다.

### transcript.md
user와 assistant 본문은 원문 그대로(단, [개인정보](#개인정보) 대상은 가린다), 도구 호출은 한 줄 요약, 도구 결과는 의미 있을 때만 짧게 인용한다. 시간순으로 적고 미화하지 않는다.
