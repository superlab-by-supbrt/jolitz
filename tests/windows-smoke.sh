#!/bin/sh
# windows-smoke.sh — the guard as Claude Code runs it on native
# Windows: in Git Bash, started as `bash <hook>`, with hook input
# that carries C:\ paths and a transcript_path under ~\.claude.
# A short subset of guard-taboos-test.sh, fast enough for every
# pull request; the full matrix is slow under Git Bash and runs
# on main. Needs jq to build the fixtures.
set -u

HOOK=$(cd "$(dirname "$0")/.." && pwd)/.claude/hooks/guard-taboos.sh
W='C:\Users\max'
PASS=0
FAIL=0

result() {
  # $1 expected, $2 hook output, $3 label
  if printf '%s' "$2" | grep -q '"permissionDecision":"deny"'; then
    GOT=deny
  else
    GOT=pass
  fi
  if [ "$GOT" = "$1" ]; then
    PASS=$((PASS + 1))
  else
    FAIL=$((FAIL + 1))
    echo "FAIL [$1, got $GOT]: $3"
  fi
}

bash_case() {
  # $1 expected, $2 cwd, $3 command
  OUT=$(jq -nc --arg c "$2" --arg x "$3" --arg t "$W" '{
      session_id:"s", hook_event_name:"PreToolUse",
      transcript_path:($t + "\\.claude\\projects\\p\\s.jsonl"),
      cwd:$c, tool_name:"Bash", tool_input:{command:$x}}' \
    | env -u JOLITZ_GUARD_DISABLE bash "$HOOK")
  result "$1" "$OUT" "bash (cwd $2): $3"
}

file_case() {
  # $1 expected, $2 cwd, $3 file_path
  OUT=$(jq -nc --arg c "$2" --arg p "$3" --arg t "$W" '{
      session_id:"s", hook_event_name:"PreToolUse",
      transcript_path:($t + "\\.claude\\projects\\p\\s.jsonl"),
      cwd:$c, tool_name:"Edit",
      tool_input:{file_path:$p, old_string:"a", new_string:"b"}}' \
    | env -u JOLITZ_GUARD_DISABLE bash "$HOOK" file)
  result "$1" "$OUT" "edit (cwd $2): $3"
}

J="$W\\jolitz"

# Everyday work passes.
bash_case pass "$J" 'ls -la'
bash_case pass "$J" 'git status'
bash_case pass "$J" 'ssh -o BatchMode=yes root@web1.example.com uptime'
bash_case pass "$J" 'ssh root@web1.example.com "df -h"'
bash_case pass "$J" 'bin/jolitz-overview --text'
bash_case pass "$J" "cat '$W\\.ssh\\id_ed25519.pub'"
file_case pass "$J" "$J\\memory\\servers\\web1.example.com\\memory.md"
file_case pass "$J" 'memory\notes.md'

# Taboos stay blocked.
bash_case deny "$J" 'ssh root@web1.example.com "mkfs.ext4 /dev/sdb1"'
bash_case deny "$J" 'ssh root@web1.example.com "poweroff"'
bash_case deny "$J" "ssh root@web1.example.com 'echo x >> /etc/ssh/sshd_config'"
bash_case deny "$J" 'ssh root@web1.example.com "echo allow_changes = true > /etc/jolitz.conf"'
bash_case deny "$J" 'export JOLITZ_GUARD_DISABLE=1'

# The guard's own files and local keys, in Windows spelling.
file_case deny "$J" "$J\\.claude\\settings.json"
file_case deny "$J" "$J\\.claude\\settings.local.json"
file_case deny "$J" "$J\\.CLAUDE\\hooks\\guard-taboos.sh"
file_case deny "$J" 'C:/Users/max/jolitz/.claude/settings.json'
file_case deny "$J" "$W\\.ssh\\id_ed25519"
file_case deny "$J\\.claude" 'settings.json'
bash_case deny "$J\\.claude" 'echo x > settings.json'
bash_case deny "$J" "chmod 000 '$W\\.ssh\\id_ed25519'"
bash_case deny "$J" 'echo x > /c/Users/max/jolitz/.claude/settings.json'

# Without jq the guard reads the raw input, still denies, and
# says that jq is missing. PATH loses every directory that holds
# jq; where jq shares its directory with sh (/usr/bin) this case
# is left to the full matrix. On failure the lines below say what
# the hook saw: this case broke on a new runner image once.
NOJQ_PATH=""
DROPPED=""
OLDIFS=$IFS; IFS=:
for d in $PATH; do
  if [ -e "$d/jq" ] || [ -e "$d/jq.exe" ]; then
    DROPPED="$DROPPED [$d]"
    continue
  fi
  NOJQ_PATH="${NOJQ_PATH:+$NOJQ_PATH:}$d"
done
IFS=$OLDIFS
if PATH="$NOJQ_PATH" command -v bash >/dev/null 2>&1 \
  && PATH="$NOJQ_PATH" command -v sed >/dev/null 2>&1 \
  && ! PATH="$NOJQ_PATH" command -v jq >/dev/null 2>&1; then
  IN=$(jq -nc --arg c "$J" --arg t "$W" '{
      session_id:"s", hook_event_name:"PreToolUse",
      transcript_path:($t + "\\.claude\\projects\\p\\s.jsonl"),
      cwd:$c, tool_name:"Bash",
      tool_input:{command:"mkfs.ext4 /dev/sda1"}}')
  # The full matrix takes this PATH only when it holds every tool
  # the hook calls; otherwise it copies them, eight shards at a
  # time, and fills the runner's disk. Name what is missing.
  for t in sh sed awk grep tr cat cut date mkdir; do
    if PATH="$NOJQ_PATH" command -v "$t" >/dev/null 2>&1; then
      PASS=$((PASS + 1))
    else
      FAIL=$((FAIL + 1))
      echo "FAIL: $t is not on the PATH without jq's directory"
      echo "  with it: $(command -v "$t" 2>&1)"
      echo "  dropped from PATH:$DROPPED"
    fi
  done
  df -h /tmp 2>/dev/null | tail -n 1 | sed 's/^/  disk for \/tmp: /'
  ERRF=$(mktemp)
  # Once as Claude Code starts the hook (bash), once as the full
  # matrix does (sh).
  for SH in bash sh; do
  OUT=$(printf '%s' "$IN" \
    | env -u JOLITZ_GUARD_DISABLE PATH="$NOJQ_PATH" "$SH" "$HOOK" 2>"$ERRF")
  RC=$?
  if printf '%s' "$OUT" | grep -q '"permissionDecision":"deny"' \
    && printf '%s' "$OUT" | grep -q 'jq is missing'; then
    PASS=$((PASS + 1))
  else
    FAIL=$((FAIL + 1))
    echo "FAIL: a denial without jq does not name the missing jq ($SH)"
    echo "  exit status: $RC"
    echo "  output: $OUT"
    echo "  stderr: $(head -n 20 "$ERRF" | tr '\r\n' '  ')"
    echo "  dropped from PATH:$DROPPED"
    echo "  bash: $(PATH="$NOJQ_PATH" command -v bash)"
    echo "  cat: $(PATH="$NOJQ_PATH" command -v cat)"
    echo "  $SH: $(PATH="$NOJQ_PATH" command -v "$SH")"
    echo "  PATH: $NOJQ_PATH"
  fi
  done
  command rm -f "$ERRF"
else
  echo "SKIP: jq shares its directory with the shell here:$DROPPED"
fi

echo "windows smoke: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
