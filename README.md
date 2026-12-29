# claude-intent

[![version](https://img.shields.io/github/v/release/jeongph/claude-intent?label=version&color=blue)](https://github.com/jeongph/claude-intent/releases)
[![license](https://img.shields.io/github/license/jeongph/claude-intent?color=lightgrey)](LICENSE)

코드를 왜 이렇게 작성했는지, 어떤 대안을 검토했는지 기록하고 나중에 찾아볼 수 있습니다.

## 왜 만들었는가

코드, 커밋 메시지, PR 설명만으로는 어떤 대안을 검토했고 왜 현재 방식을 선택했는지 파악하기 어려울 때가 있습니다. ADR에 결정 이유를 남길 수도 있지만, 작업 후 별도로 작성해야 하는 부담이 있습니다.

이 플러그인은 Claude Code와 나눈 대화에서 결정 이유를 정리해 기록으로 저장하고, 저장한 위치와 비워 두거나 가린 항목을 알려 줍니다.

## 동작 원칙

- **기존 결정 보존**: 옛 결정의 본문을 수정하지 않고 새 기록을 추가한다. `supersedes`(대체), `refines`(보강), `retracts`(철회)로 결정 간 관계를 연결한다
- **묻지 않고 저장**: 기록을 요청하면 범위, 제목, 초안 승인을 묻지 않고 바로 저장한 뒤, 저장한 파일 경로와 비워 두거나 가린 항목을 보고한다. 전문은 파일에서 확인하고, 대화에서 보고 싶으면 "전문 보여 줘"라고 말한다. 저장 전에 초안을 보고 싶으면 "검수하고 저장해줘"처럼 말하거나 프로젝트 지침(`CLAUDE.md`, `AGENTS.md`)에 검수를 요구한다고 적는다. 아직 커밋하지 않은 기록은 말하면 바로 고친다
- **지어내지 않음**: 대화나 git 변경에서 근거를 짚을 수 없는 내용은 쓰지 않는다. 대화에 없던 가정이나 대안은 비워 두고 보고에서 알린다. 원문 발췌(`transcript.md`)가 근거로 함께 남는다
- **되돌릴 수 없는 것만 확인**: 철회 대상을 `#ID` 없이 키워드로 찾았을 때는 대상이 맞는지 한 번 확인한다
- **개인정보 최소화**: 작성자는 기록을 작성한 주체(기본 `claude`)로 적는다. 세션 ID는 프로젝트 지침이 요구할 때만 남긴다. 비밀값, 비공개 접속 정보, 사람의 실명과 연락처는 `[비공개 처리]`로 가리고, 경로는 저장소 기준 상대 경로나 `~`로 줄인다. 프로젝트 지침에 작성자 표기나 개인정보 규칙이 있으면 함께 따른다. 이미 저장된 기록의 작성자와 세션 ID는 결정 내용이 아닌 메타데이터라 직접 정리해도 된다. 다만 git 이력에는 이전 값이 남는다
- **git을 건드리지 않음**: 커밋 trailer는 사용자가 직접 추가한다. 도구가 git history를 자동으로 amend하지 않는다

## 향후 방향

장기적으로는 코드와 결정 이유를 연결하는 저장소를 목표로 합니다. 코드의 결정 이유를 추적하는 why-blame, 가정 검증, 의도 기반 검색은 향후 검토할 기능이며 현재는 제공하지 않습니다.

## 스킬

| 스킬 | 동작 | 비유 |
|---|---|---|
| `intent-record` | 현재 작업 사이클의 의도를 추출해 저장 | `git commit` |
| `intent-why` | 코드나 키워드로 과거 결정 역추적 | `git blame` |
| `intent-refine` | 기록된 결정에 근거나 가정을 나중에 보강 (코드 변경 불필요) | 각주·보론 |
| `intent-retract` | 기록된 결정을 대체 없이 철회 (이유가 기록으로 남음) | `git revert` |

### 관계 모델

| forward | backward | 의미 |
|---|---|---|
| `supersedes` | `superseded_by` | 뒤집고 **대체** (새 방향 있음) |
| `refines` | `refined_by` | 같은 방향 **정교화** (옛 결정 여전히 유효) |
| `retracts` | `retracted_by` | **철회** (무효화, 대체 없음) |

예외적으로 기존 결정의 backward 필드는 갱신할 수 있다. 새 결정과의 관계를 표시하기 위한 변경이며, 그 필드 하나만 수정하고 본문은 그대로 둔다.

## 사용 흐름

작업 마치고:

> "이번 사이클 정리해줘"

→ `intent-record` 스킬 발동 → 대화 기록에서 의도, 대안, 근거, 가정 추출 → `docs/intent/<NNNN>-<slug>/decision.md` + `transcript.md` 저장 → 저장 보고 (파일 경로, 범위, 비워 두거나 가린 항목, 겹친 번호)

저장 전에 초안을 먼저 보고 싶을 때:

> "이번 사이클 정리해줘. 검수하고 저장해줘"

→ 초안 전문 표시 → 승인 후 저장

나중에:

> "src/retry.ts 왜 이래?"

→ `intent-why` 스킬 발동 → frontmatter와 본문 검색 → 관련 결정 표시 + 관계 체인 추적 (철회된 결정은 ⚠️ 경고)

결정이 더 명확해졌거나 무효가 됐을 때:

> "#0042에 근거 보강해줘" → `intent-refine` (코드 변경 없이 정교화)
>
> "#0042 없던 걸로 기록해줘" → `intent-retract` (대체 없이 철회, 이유 기록)

## 데이터 모델

저장 위치: 사용하는 프로젝트의 `docs/intent/`

```
docs/intent/
├── 0001-add-retry-backoff/
│   ├── decision.md                   # 정제본 (yaml frontmatter + 본문)
│   └── transcript.md                 # raw 대화 발췌
└── 0002-tighten-jitter/
    ├── decision.md
    └── transcript.md
```

자세한 데이터 형식은 [skills/intent-record/SKILL.md](skills/intent-record/SKILL.md)의 "데이터 형식" 절 참고.

### 예전 버전이 만든 목차(`_INDEX.md`·`INDEX.md`)

0.7.0부터 `docs/intent/_INDEX.md`를 만들거나 갱신하지 않는다. 시간순은 디렉토리 번호가, 결정 사이의 관계는 각 `decision.md`의 frontmatter가 담고, `intent-why`는 frontmatter와 본문을 직접 검색한다. 목차는 커밋되는 파일이라 여러 브랜치가 동시에 기록을 남길 때마다 충돌했다. 남아 있는 `_INDEX.md`·`INDEX.md`는 스킬이 읽지도, 고치지도, 지우지도 않는다. 목차의 내용은 각 `decision.md`에도 있으므로, 직접 덧붙인 내용이 없다면 지워도 된다.

### 번호가 겹쳤을 때

여러 브랜치가 같은 번호로 기록하면 디렉토리 이름이 달라 충돌 없이 병합되고, 번호가 겹친다. `intent-record`는 기록할 때, `intent-why`는 조회할 때 겹친 번호를 알려 준다. 번호를 자동으로 옮기지는 않으니, 한쪽을 가장 큰 번호 + 1로 직접 옮긴다. 고칠 곳은 다음과 같다.

- 옮기는 기록: 디렉토리 이름, `id`, `transcript.md` 제목의 번호
- 그 기록을 가리키는 다른 기록: 관계 필드, 정교화와 철회 기록 본문의 `대상: #<번호>`, 그 밖에 본문에서 언급한 `#<번호>`

이미 커밋한 메시지의 `Intent: <번호>`는 옛 번호로 남는다.

## 설치

[jeongph/claude-plugins 마켓플레이스](https://github.com/jeongph/claude-plugins)에서 설치한다.

마켓플레이스 등록(최초 1회):

```
/plugin marketplace add jeongph/claude-plugins
```

플러그인 설치:

```
/plugin install claude-intent@jeongph-claude-plugins
```

로컬 개발 시에는 저장소를 clone한 뒤 `claude --plugin-dir <경로>`로 로드한다.

## 평가

`evals/`의 케이스는 임시 git 저장소에서 스킬을 실행해 생성된 기록과 답변을 검사한다. 대부분 정규식으로, 일부는 파일 유무와 스킬 호출 여부, LLM 판정으로 검사한다. 스킬 템플릿, 개인정보 규칙, 조회 규칙을 바꾸면 실행한다.

```
claude plugin eval . --scaffold --ablation none --allow-tools Write Edit Bash --no-publish
```

- 케이스마다 `scaffold.sh`로 저장소를 준비하므로 `--scaffold`가 필요하다.
- 케이스당 2회 실행하며 실제 모델을 호출하므로 비용이 든다. `--max-cost-usd`로 상한을 둘 수 있다.
- 결과는 `evals/results/`에 쌓이며 git에서 제외된다. `--no-publish`가 없으면 보고서가 claude.ai에 게시된다.

커밋 뒤 기록을 제안하는 훅은 모델 없이 `bash tests/suggest-on-commit.test.sh`로 확인한다.

## License

MIT
