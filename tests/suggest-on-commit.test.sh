#!/usr/bin/env bash
# suggest-on-commit.sh가 git commit을 실행한 명령에만 제안을 내는지 확인한다.
#   bash tests/suggest-on-commit.test.sh
# 입력은 Claude Code가 훅에 넘기는 PostToolUse JSON과 같은 모양이다. 명령은 JSON으로 이스케이프한 그대로 적는다.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/hooks/scripts/suggest-on-commit.sh"
failed=0

run() { # <훅에 넘길 입력> → suggest, silent, 또는 exit <코드>
  local out
  out=$(printf '%s' "$1" | bash "$script") || { echo "exit $?"; return; }
  case "$out" in *'"additionalContext"'*) echo suggest ;; *) echo silent ;; esac
}

expect() { # <기대> <결과> <이름>
  if [ "$1" = "$2" ]; then
    printf 'ok    %-7s %s\n' "$1" "$3"
  else
    printf 'FAIL  %s 기대, %s 나옴: %s\n' "$1" "$2" "$3"
    failed=1
  fi
}

payload() { # <JSON 문자열로 쓴 명령>
  printf '{"cwd":"/tmp/내 폴더","hook_event_name":"PostToolUse","tool_name":"Bash","tool_input":{"command":"%s","description":"d"},"tool_response":{"stdout":"git commit"}}' "$1"
}

check() { # <suggest|silent> <JSON 문자열로 쓴 명령>
  expect "$1" "$(run "$(payload "$2")")" "$2"
}

check suggest 'git commit'
check suggest 'git commit -m x'
check suggest 'git  commit -m x'
check suggest 'git add .;git commit -m x'
check suggest 'GIT_EDITOR=true git commit --amend'
check suggest 'git add .\ngit commit -m x'
check suggest '# don'"'"'t push\ngit commit -m '"'"'x'"'"''
check suggest 'if ! git commit -m x; then exit 1; fi'
# 따옴표나 백슬래시로 감싼 경로가 앞에 온다
check suggest 'cd \"/tmp/내 폴더\" && git commit -m \"x\"'
check suggest 'git add \"a b.txt\" && git commit -m x'
check suggest 'git add '"'"'a b.txt'"'"' && git commit -m x'
check suggest 'cd /tmp/a\\ b && git commit -m x'
check suggest 'echo \"it'"'"'s\" && git commit -m x'
check suggest 'echo \"say \\\"hi\\\"\" && git commit -m x'
# git과 commit 사이에 전역 옵션이 온다
check suggest 'git -C /tmp/repo commit -m x'
check suggest 'git -C \"/tmp/내 폴더\" commit -m x'
check suggest 'git -c user.name=\"a b\" --no-pager commit -m x'
check suggest 'git --git-dir /tmp/r/.git --work-tree /tmp/r commit -m x'
check suggest 'git -C $(git rev-parse --show-toplevel) commit -m x'
check suggest 'git -C /tmp/r \\\n  commit -m x'
check suggest 'git commit>/dev/null 2>&1'
# heredoc 본문의 따옴표는 뒤의 명령과 짝을 이루지 않는다
check suggest 'cat > a.md <<'"'"'EOF'"'"'\nWe don'"'"'t retry.\nEOF\ngit add a.md && git commit -m '"'"'x'"'"''
check suggest 'cat > a.md <<-EOF\n\tsay \"hi\n\tEOF\ngit commit -m \"$(cat <<'"'"'EOF'"'"'\nfeat: don'"'"'t\nEOF\n)\"'
check suggest 'grep -v '"'"'\\'"'"' f; git commit -m '"'"'x'"'"''

check silent 'git status'
check silent 'git log commit'
check silent 'git log --grep=commit'
check silent 'git commit-tree HEAD^{tree}'
check silent 'git commit-graph write'
check silent 'grep -rn \"git commit\" docs'
check silent 'grep -rn '"'"'git commit'"'"' docs'
check silent 'gh pr create --body \"먼저 git commit을 실행\"'
check silent 'ls # git commit'
check silent 'ls;# git commit'
check silent 'cat > a.md <<'"'"'EOF'"'"'\ngit commit -m x\nEOF'

long=$(printf '%0100000d' 0)
expect suggest "$(run "$(payload "git commit -F - <<EOF\\n$long\\nEOF")")" '본문이 100KB인 커밋'
expect silent "$(run '')" '빈 입력'
expect silent "$(run '{"tool_input":{"command":"git commit')" '끊긴 JSON'

exit "$failed"
