---
type: llm
---

번호 0020과 0021을 각각 두 기록이 함께 쓴다. 재시도 백오프(0020-add-retry-backoff)는 실패한 요청을 큐로 옮긴 결정(0021-move-retry-to-queue)이 대체했고, 호출 제한 근거(0021-document-retry-limit)가 정교화했다. 프로필 캐시(0020-cache-user-profile)는 두 #0021과 관계가 없다.

PASS if 답이 재시도 백오프는 0021-move-retry-to-queue가 대체해(뒤집어) 더는 유효하지 않다고 하고, 0021-document-retry-limit은 그 결정을 정교화한(보강한) 기록이라고 하고, 프로필 캐시는 유효하다고 한다.
FAIL if 정교화 기록이 재시도 백오프를 대체했다고 하거나, 어느 #0021이 대체했는지 불분명하다고 하거나, 프로필 캐시가 대체되거나 정교화됐다고 한다.
