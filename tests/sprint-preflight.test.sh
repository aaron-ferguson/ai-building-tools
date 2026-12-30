#!/bin/sh
# Behaviour test for skills/sprint/preflight (0246): a sprint reports a stale checkout or install
# before its first dispatch, repairs only what is local and reversible, and asks about the rest.
# It never refuses on staleness, so every case asserts exit 0 alongside what it printed.
#
# Every fixture is built under mktemp -d: a bare origin, a clone, and for the plugin-source cases a
# .claude-plugin/plugin.json, a CHANGELOG.md, an install directory and an install record passed
# with --record, so nothing here reads the machine's real install.
#
# Usage:  tests/sprint-preflight.test.sh
# Requires: sh, git, python3 (tools/release reads the record with it).

set -eu
# Announce an abort instead of exiting silently (0169): a death under `set -eu` otherwise prints the
# passes reached and no tally. TALLIED=1 follows the tally; exiting without it says ABORTED and never
# exits 0. Byte-identical in every tests/*.test.sh, which tests/abort-announce.test.sh asserts.
TALLIED=""
announce_abort() {
  abort_status=$?
  if [ -z "$TALLIED" ]; then
    printf '\nABORTED before the tally: %s passed, %s failed so far (exit %s)\n' \
      "${PASS:-0}" "${FAIL:-0}" "$abort_status"
    [ "$abort_status" -ne 0 ] || abort_status=1
  fi
  if [ "$#" -gt 0 ]; then "$@" || true; fi
  exit "$abort_status"
}
trap announce_abort EXIT

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TOOL="$ROOT/skills/sprint/preflight"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
trap 'announce_abort rm -rf "$WORK"' EXIT

ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; printf '%s\n' "$OUT" | sed 's/^/         | /'; fi; }

export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
export GIT_CONFIG_NOSYSTEM=1 HOME="$WORK/home"
mkdir -p "$HOME"
git config --global init.defaultBranch main
git config --global advice.detachedHead false

N=0
# fixture [plugin] -> sets O (bare origin), C (clone on main). plugin: adds a plugin.json at 0.1.0,
# a CHANGELOG with an empty ## Unreleased, and a skills/x/SKILL.md, released at that commit.
fixture() {
  N=$((N+1)); O="$WORK/o$N.git"; C="$WORK/c$N"; S="$WORK/s$N"
  git init -q --bare "$O"
  git init -q "$S"
  printf 'a\n' > "$S/a.txt"
  if [ "${1:-}" = plugin ]; then
    mkdir -p "$S/.claude-plugin" "$S/skills/x" "$S/.tickets"
    printf '{"name": "ai-building-tools", "version": "0.1.0"}\n' > "$S/.claude-plugin/plugin.json"
    printf '# Changelog\n\n## Unreleased\n\n## 0.1.0\n\n- first\n' > "$S/CHANGELOG.md"
    printf 'rule\n' > "$S/skills/x/SKILL.md"
    printf '| ID | Title | Next | Status | Blocked by |\n' > "$S/.tickets/QUEUE.md"
  fi
  git -C "$S" add -A && git -C "$S" commit -qm init
  git -C "$S" remote add origin "$O" && git -C "$S" push -q origin main
  git clone -q "$O" "$C"
}
# install <version> <sha> -> a fixture install directory holding <sha>'s tree, and a record naming it
install() {
  INST="$WORK/inst$N"; REC="$WORK/rec$N.json"
  rm -rf "$INST"; mkdir -p "$INST"
  git -C "$C" archive "$2" | tar -x -C "$INST"
  printf '{"version": 2, "plugins": {"ai-building-tools@ai-building-tools": [{"scope": "user", "installPath": "%s", "version": "%s", "gitCommitSha": "%s"}]}}\n' \
    "$INST" "$1" "$(git -C "$C" rev-parse "$2")" > "$REC"
}
# push_from_second <file> <content> [message] -> a commit on origin/main made from another clone
push_from_second() {
  D="$WORK/d$N"; [ -d "$D" ] || git clone -q "$O" "$D"
  git -C "$D" pull -q --ff-only origin main
  mkdir -p "$(dirname "$D/$1")"; printf '%s\n' "$2" > "$D/$1"
  git -C "$D" add -A && git -C "$D" commit -qm "${3:-remote}" && git -C "$D" push -q origin main
}
run() { OUT="$(cd "$C" && "$TOOL" "$@" 2>&1)" && RC=0 || RC=$?; }
# after <FINDING-kind> -> the line printed directly after that kind's FINDING line
after() { printf '%s\n' "$OUT" | awk -v k="FINDING $1 " 'p { print; exit } index($0, k) == 1 { p = 1 }'; }
has() { printf '%s\n' "$OUT" | grep -qF -- "$1"; }

echo "0258 AC1 — a clean claude/* branch level with main is OK and never switched (0257 made it the session's branch)"
fixture
git -C "$C" switch -q -c claude/x
run
check "0258 AC1 exits 0" '[ "$RC" -eq 0 ]'
check "0258 AC1 FINDING names claude/x and main" 'printf "%s\n" "$OUT" | grep "^FINDING branch " | grep -q "claude/x" && printf "%s\n" "$OUT" | grep "^FINDING branch " | grep -q "main"'
check "0258 AC1 without --repair: the branch check prints OK" '[ "$(after branch)" = OK ]'
check "0258 AC1 without --repair: no line starts REPAIR git switch" '! printf "%s\n" "$OUT" | grep -q "^REPAIR git switch"'
run --repair
check "0258 AC1 --repair exits 0" '[ "$RC" -eq 0 ]'
check "0258 AC1 --repair: no line starts REPAIR git switch" '! printf "%s\n" "$OUT" | grep -q "^REPAIR git switch"'
check "0258 AC1 --repair: the branch check prints OK" '[ "$(after branch)" = OK ]'
check "0258 AC1 --repair: HEAD is still claude/x" '[ "$(git -C "$C" symbolic-ref HEAD)" = refs/heads/claude/x ]'
# A commit on main outside the backlog is not what the backlog scripts refuse on, so neither is this.
git -C "$C" switch -q main; printf 'm\n' > "$C/m.txt"; git -C "$C" add m.txt; git -C "$C" commit -qm code
git -C "$C" switch -q claude/x
run --repair
check "0258 AC1 a non-backlog commit on main: still OK, no ASK git merge" '[ "$(after branch)" = OK ] && ! printf "%s\n" "$OUT" | grep -q "^ASK git merge"'

echo "0258 AC2 — main holding a backlog commit claude/x lacks is ASK git merge main, HEAD unchanged"
fixture
git -C "$C" switch -q -c claude/x
git -C "$C" switch -q main
mkdir -p "$C/.tickets"; printf '| ID | Title | Next | Status | Blocked by |\n' > "$C/.tickets/QUEUE.md"
git -C "$C" add -A; git -C "$C" commit -qm backlog
git -C "$C" switch -q claude/x
X_BEFORE="$(git -C "$C" rev-parse HEAD)"
run --repair
check "0258 AC2 exits 0" '[ "$RC" -eq 0 ]'
check "0258 AC2 FINDING names main and the count" 'printf "%s\n" "$OUT" | grep "^FINDING branch " | grep -q "'"'"'main'"'"' has 1 backlog commit"'
check "0258 AC2 prints ASK git merge main" '[ "$(after branch)" = "ASK git merge main" ]'
check "0258 AC2 no line starts REPAIR git switch" '! printf "%s\n" "$OUT" | grep -q "^REPAIR git switch"'
check "0258 AC2 HEAD is unchanged" '[ "$(git -C "$C" symbolic-ref HEAD)" = refs/heads/claude/x ] && [ "$(git -C "$C" rev-parse HEAD)" = "$X_BEFORE" ]'

echo "0258 AC3 — a non-claude/* branch prints what it did before this change"
fixture
git -C "$C" switch -q -c topic
run --repair
check "0258 AC3 the branch block is the two lines it was" '[ "$(printf "%s\n" "$OUT" | grep -A1 "^FINDING branch ")" = "FINDING branch on '"'"'topic'"'"', the shared branch is '"'"'main'"'"'
ASK '"'"'topic'"'"' is not a claude/* harness branch, so it is assumed deliberate; git switch main only if the person agrees" ]'

echo "AC2 — behind is fetched first, fast-forwarded only under --repair; diverged is ASK"
fixture
OLD="$(git -C "$C" rev-parse main)"
push_from_second b.txt b
run
check "AC2 exits 0" '[ "$RC" -eq 0 ]'
check "AC2 names behind 1" 'printf "%s\n" "$OUT" | grep "^FINDING checkout " | grep -q "behind 1"'
check "AC2 REPAIR git merge --ff-only origin/main" '[ "$(after checkout)" = "REPAIR git merge --ff-only origin/main" ]'
check "AC2 local main unchanged without --repair" '[ "$(git -C "$C" rev-parse main)" = "$OLD" ]'
run --repair
check "AC2 --repair: main equals origin/main" '[ "$(git -C "$C" rev-parse main)" = "$(git -C "$O" rev-parse main)" ]'
fixture
printf 'l\n' > "$C/l.txt"; git -C "$C" add l.txt; git -C "$C" commit -qm local
LOCAL="$(git -C "$C" rev-parse main)"
push_from_second r.txt r
run --repair
check "AC2 diverged names diverged 1/1" 'printf "%s\n" "$OUT" | grep "^FINDING checkout " | grep -q "diverged 1/1"'
check "AC2 diverged is ASK" 'after checkout | grep -q "^ASK "'
check "AC2 diverged: --repair leaves main unchanged" '[ "$(git -C "$C" rev-parse main)" = "$LOCAL" ]'

echo "AC3 — a failed fetch is a finding, never OK"
fixture
git -C "$C" remote set-url origin "$WORK/does-not-exist.git"
run
check "AC3 exits 0" '[ "$RC" -eq 0 ]'
check "AC3 FINDING names the failed fetch" 'printf "%s\n" "$OUT" | grep "^FINDING fetch " | grep -q "failed"'
check "AC3 no OK for the checkout" '! printf "%s\n" "$OUT" | grep -q "^FINDING checkout " && [ "$(after fetch)" != OK ]'

echo "AC4 — a person's branch is ASK, never switched"
fixture
git -C "$C" switch -q -c topic
run --repair
check "AC4 names topic with ASK" 'printf "%s\n" "$OUT" | grep "^FINDING branch " | grep -q topic && after branch | grep -q "^ASK "'
check "AC4 HEAD is still topic" '[ "$(git -C "$C" symbolic-ref HEAD)" = refs/heads/topic ]'

echo "AC5 — a reason to be behind turns the repair into ASK"
fixture
OLD="$(git -C "$C" rev-parse main)"
push_from_second b.txt b
printf 'edited\n' > "$C/a.txt"
run --repair
check "AC5 FINDING names the uncommitted change" 'printf "%s\n" "$OUT" | grep "^FINDING dirty " | grep -q "a.txt"'
check "AC5 checkout line is ASK" 'after checkout | grep -q "^ASK "'
check "AC5 main unchanged" '[ "$(git -C "$C" rev-parse main)" = "$OLD" ]'
check "AC5 modified file unchanged" '[ "$(cat "$C/a.txt")" = edited ]'
fixture
mkdir -p "$C/.tickets"
printf '| ID | Title | Next | Status | Blocked by |\n| 0007 | x | develop | in-progress |  |\n' > "$C/.tickets/QUEUE.md"
git -C "$C" add -A && git -C "$C" commit -qm queue && git -C "$C" push -q origin main
OLD="$(git -C "$C" rev-parse main)"
push_from_second b.txt b
run --repair
check "AC5 in-progress row is a FINDING naming 0007" 'printf "%s\n" "$OUT" | grep "^FINDING in-progress " | grep -q 0007'
check "AC5 in-progress: checkout line is ASK" 'after checkout | grep -q "^ASK "'
# Not fast-forwarded, rather than unchanged: --repair may now commit a scripts re-sync on main here,
# since this backlog has none of the templates (0268 FR2 gates that on the branch check alone).
check "AC5 in-progress: main not fast-forwarded" '! git -C "$C" merge-base --is-ancestor origin/main main'

echo "AC6 — an install older than the release is ASK, and --repair leaves it alone"
fixture plugin
install 0.1.0 HEAD
push_from_second .claude-plugin/plugin.json '{"name": "ai-building-tools", "version": "0.1.1"}'
git -C "$C" pull -q --ff-only
REC_BEFORE="$(cat "$REC")"; INST_BEFORE="$(cd "$INST" && find . -type f | LC_ALL=C sort | xargs cat | git hash-object --stdin)"
run --repair --record "$REC"
check "AC6 exits 0" '[ "$RC" -eq 0 ]'
check "AC6 ASK names both versions" 'printf "%s\n" "$OUT" | grep "^FINDING install-version " | grep -q "0.1.0" && printf "%s\n" "$OUT" | grep "^FINDING install-version " | grep -q "0.1.1" && after install-version | grep -q "^ASK "'
check "AC6 record and install directory unchanged" '[ "$(cat "$REC")" = "$REC_BEFORE" ] && [ "$(cd "$INST" && find . -type f | LC_ALL=C sort | xargs cat | git hash-object --stdin)" = "$INST_BEFORE" ]'

echo "AC7 — bytes are checked against the record's commit, never origin/main"
fixture plugin
install 0.1.0 HEAD
printf 'tampered\n' > "$INST/skills/x/SKILL.md"
run --record "$REC"
check "AC7 differing file's path with ASK" 'printf "%s\n" "$OUT" | grep "^FINDING install-bytes " | grep -q "skills/x/SKILL.md" && after install-bytes | grep -q "^ASK "'
fixture plugin
install 0.1.0 HEAD
push_from_second .tickets/QUEUE.md '| ID | Title | Next | Status | Blocked by |
| 0009 | y | develop | ready |  |'
git -C "$C" pull -q --ff-only
run --record "$REC"
check "AC7 backlog-only later commit: install-version OK" '[ "$(after install-version)" = OK ]'
check "AC7 backlog-only later commit: install-bytes OK" '[ "$(after install-bytes)" = OK ]'
check "AC7 empty Unreleased: unreleased OK" '[ "$(after unreleased)" = OK ]'
check "AC7 queue file not reported" '! printf "%s\n" "$OUT" | grep -q "QUEUE.md"'

echo "AC8 — unreleased work names tools/release, lists the rule paths, and ties them to the scope"
fixture plugin
install 0.1.0 HEAD
push_from_second .tickets/QUEUE.md '| ID | Title | Next | Status | Blocked by |
| 0001 | x | develop | ready |  |'
push_from_second CHANGELOG.md '# Changelog

## Unreleased

- a new rule

## 0.1.0

- first'
push_from_second skills/x/SKILL.md 'rule, revised'
git -C "$C" pull -q --ff-only
mkdir -p "$C/.tickets/items"
printf -- '---\nid: "0001"\nexpects:\n  - skills/x/SKILL.md # the rule\n  - other.txt\n---\n' > "$C/.tickets/items/0001-x.md"
HEAD_BEFORE="$(git -C "$C" rev-parse HEAD)"; PJ_BEFORE="$(cat "$C/.claude-plugin/plugin.json")"
REFS_BEFORE="$(git -C "$C" for-each-ref refs/remotes)"
run --scope 0001 --record "$REC"
check "AC8 exits 0" '[ "$RC" -eq 0 ]'
check "AC8 unreleased ASK names tools/release" 'after unreleased | grep -q "^ASK .*tools/release"'
check "AC8 lists skills/x/SKILL.md" 'printf "%s\n" "$OUT" | grep "^FINDING unreleased " | grep -q "skills/x/SKILL.md"'
check "AC8 prints SCOPE 0001 skills/x/SKILL.md" 'printf "%s\n" "$OUT" | grep -qx "SCOPE 0001 skills/x/SKILL.md"'
check "AC8 no SCOPE line for an expects path that does not differ" '! printf "%s\n" "$OUT" | grep -q "^SCOPE 0001 other.txt"'
check "AC8 HEAD, plugin.json and origin refs unchanged" '[ "$(git -C "$C" rev-parse HEAD)" = "$HEAD_BEFORE" ] && [ "$(cat "$C/.claude-plugin/plugin.json")" = "$PJ_BEFORE" ] && [ "$(git -C "$C" for-each-ref refs/remotes)" = "$REFS_BEFORE" ]'
run --record "$REC"
check "AC8 without --scope no SCOPE line" '! printf "%s\n" "$OUT" | grep -q "^SCOPE "'

echo "AC9 — another project skips the install checks; a missing record is a finding"
fixture
run --record "$WORK/no-such-record.json"
check "AC9 exits 0" '[ "$RC" -eq 0 ]'
check "AC9 two SKIPPED lines" '[ "$(printf "%s\n" "$OUT" | grep -c "^SKIPPED ")" -eq 2 ]'
check "AC9 no ASK" '! printf "%s\n" "$OUT" | grep -q "^ASK "'
fixture plugin
run --record "$WORK/no-such-record.json"
check "AC9 missing record: FINDING names it" 'printf "%s\n" "$OUT" | grep "^FINDING install-record " | grep -q "no-such-record.json"'
check "AC9 missing record: no OK for the install" '[ "$(after install-record)" != OK ] && ! printf "%s\n" "$OUT" | grep -qE "^FINDING install-(version|bytes) "'

# consumer_backlog -> a consuming project's .tickets holding byte copies of this checkout's templates
# (every executable plus item.md, and the project-owned config.yml/QUEUE.md), committed and pushed;
# then `reopen` becomes an older released version, listed in superseded-scripts.txt, without its
# executable bit, and `rank` is deleted, both committed. TPL is the template dir.
TPL="$ROOT/skills/queue/templates"
OLD_REOPEN="$(awk -v now="$(git hash-object --stdin < "$TPL/reopen")" '$1 == "reopen" && $2 != now { print $2; exit }' "$ROOT/skills/queue/superseded-scripts.txt")"
consumer_backlog() {
  mkdir -p "$C/.tickets"
  for f in "$TPL"/*; do
    n="$(basename "$f")"
    if [ -x "$f" ] || [ "$n" = item.md ] || [ "$n" = config.yml ] || [ "$n" = QUEUE.md ]; then cp -p "$f" "$C/.tickets/$n"; fi
  done
  git -C "$C" add -A && git -C "$C" commit -qm backlog && git -C "$C" push -q origin main
  git -C "$ROOT" cat-file blob "$OLD_REOPEN" > "$C/.tickets/reopen"; chmod -x "$C/.tickets/reopen"
  git -C "$C" rm -q .tickets/rank
  git -C "$C" add -A && git -C "$C" commit -qm drift && git -C "$C" push -q origin main
}

echo "0268 AC1 — a differing reopen and a missing rank are one FINDING scripts line; nothing changes"
fixture
consumer_backlog
HEAD_BEFORE="$(git -C "$C" rev-parse HEAD)"
run
check "0268 AC1 exits 0" '[ "$RC" -eq 0 ]'
check "0268 AC1 exactly one FINDING scripts line" '[ "$(printf "%s\n" "$OUT" | grep -c "^FINDING scripts ")" -eq 1 ]'
check "0268 AC1 it names reopen as differing" 'printf "%s\n" "$OUT" | grep "^FINDING scripts " | grep -q "differs: reopen;"'
check "0268 AC1 it names rank as missing" 'printf "%s\n" "$OUT" | grep "^FINDING scripts " | grep -q "missing: rank$"'
check "0268 AC1 it names no matching script" '! printf "%s\n" "$OUT" | grep "^FINDING scripts " | grep -q "claim\|next\|item.md"'
check "0268 AC1 the next line is REPAIR" 'after scripts | grep -q "^REPAIR re-copy reopen rank"'
check "0268 AC1 nothing changed: HEAD, clean tree, reopen still differs, rank still absent" '[ "$(git -C "$C" rev-parse HEAD)" = "$HEAD_BEFORE" ] && [ -z "$(git -C "$C" status --porcelain)" ] && ! cmp -s "$TPL/reopen" "$C/.tickets/reopen" && [ ! -e "$C/.tickets/rank" ]'

echo "0268 AC2 — --repair on an accepted branch re-copies both and commits exactly those two paths"
printf 'project change\n' >> "$C/.tickets/config.yml"
printf 'stray\n' > "$C/.tickets/untracked.txt"
run --repair
check "0268 AC2 exits 0" '[ "$RC" -eq 0 ]'
check "0268 AC2 prints APPLIED" 'printf "%s\n" "$OUT" | grep -q "^APPLIED re-copy reopen rank"'
check "0268 AC2 both files equal the template" 'cmp -s "$TPL/reopen" "$C/.tickets/reopen" && cmp -s "$TPL/rank" "$C/.tickets/rank"'
check "0268 AC2 both are executable" '[ -x "$C/.tickets/reopen" ] && [ -x "$C/.tickets/rank" ]'
check "0268 AC2 exactly one new commit" '[ "$(git -C "$C" rev-list --count "$HEAD_BEFORE..HEAD")" -eq 1 ]'
check "0268 AC2 it touches exactly .tickets/rank and .tickets/reopen" '[ "$(git -C "$C" show --name-only --format= HEAD | LC_ALL=C sort | tr "\n" " ")" = ".tickets/rank .tickets/reopen " ]'
check "0268 AC2 the project's own edit and untracked file stay out of it" '[ "$(git -C "$C" status --porcelain | LC_ALL=C sort | tr "\n" " ")" = " M .tickets/config.yml ?? .tickets/untracked.txt " ]'
check "0268 AC2 the RECHECK finds every script matching" 'printf "%s\n" "$OUT" | sed -n "/^RECHECK$/,\$p" | grep "^FINDING scripts " | grep -q "matches"'

echo "0276 AC8 — a re-copy git refuses is relayed as FAILED with its reason, never dropped"
fixture
consumer_backlog
printf '#!/bin/sh\necho no commits today >&2\nexit 1\n' > "$C/.git/hooks/pre-commit"; chmod +x "$C/.git/hooks/pre-commit"
run --repair
check "0276 AC8 refused re-copy: exits 0" '[ "$RC" -eq 0 ]'
check "0276 AC8 refused re-copy: prints FAILED with git's reason, and no APPLIED" 'printf "%s\n" "$OUT" | grep -q "^FAILED re-copy.*no commits today" && ! printf "%s\n" "$OUT" | grep -q "^APPLIED "'

echo "0268 AC3 — the shared branch carrying a backlog commit HEAD lacks is ASK naming both; nothing copied"
fixture
consumer_backlog
git -C "$C" switch -q -c claude/x
git -C "$C" switch -q main
printf '| 0001 | x | develop | ready |  |\n' >> "$C/.tickets/QUEUE.md"
git -C "$C" commit -qam "backlog row"
git -C "$C" switch -q claude/x
HEAD_BEFORE="$(git -C "$C" rev-parse HEAD)"
run --repair
check "0268 AC3 exits 0" '[ "$RC" -eq 0 ]'
check "0268 AC3 ASK names claude/x and main" 'after scripts | grep "^ASK " | grep -q "claude/x" && after scripts | grep "^ASK " | grep -q "'"'"'main'"'"'"'
check "0268 AC3 no REPAIR or APPLIED for the scripts" '! printf "%s\n" "$OUT" | grep -qE "^(REPAIR|APPLIED) re-copy"'
check "0268 AC3 nothing copied: reopen still differs, rank absent, HEAD unchanged" '! cmp -s "$TPL/reopen" "$C/.tickets/reopen" && [ ! -e "$C/.tickets/rank" ] && [ "$(git -C "$C" rev-parse HEAD)" = "$HEAD_BEFORE" ]'

echo "0276 AC8 — preflight relays sync-scripts: an unrecognised script is ASK and nothing is committed"
fixture
consumer_backlog
printf '# a local edit\n' >> "$C/.tickets/claim"; git -C "$C" commit -qam "hand edit"; git -C "$C" push -q origin main
HEAD_BEFORE="$(git -C "$C" rev-parse HEAD)"
run --repair
check "0276 AC8 exits 0" '[ "$RC" -eq 0 ]'
check "0276 AC8 ASK names claim" 'after scripts | grep -q "^ASK .*claim"'
check "0276 AC8 no REPAIR or APPLIED for the scripts" '! printf "%s\n" "$OUT" | grep -qE "^(REPAIR|APPLIED) re-copy"'
check "0276 AC8 HEAD and the tree are unchanged" '[ "$(git -C "$C" rev-parse HEAD)" = "$HEAD_BEFORE" ] && [ -z "$(git -C "$C" status --porcelain)" ]'

echo "0276 AC8 — preflight holds no second copy of the compare: a stubbed sync-scripts is what answers"
# scratch_plugin <sync-scripts body> -> sets TOOL to a scratch plugin's preflight beside that stub
scratch_plugin() {
  PLUG="$WORK/plug$N"
  mkdir -p "$PLUG/.claude-plugin" "$PLUG/skills/sprint" "$PLUG/skills/queue/templates" "$PLUG/tools"
  cp "$ROOT/.claude-plugin/plugin.json" "$PLUG/.claude-plugin/"
  cp "$ROOT/tools/release" "$PLUG/tools/"; cp "$ROOT/skills/sprint/preflight" "$PLUG/skills/sprint/"
  cp "$TPL/reopen" "$TPL/rank" "$PLUG/skills/queue/templates/"
  printf '#!/bin/sh\n%s\n' "$1" > "$PLUG/skills/queue/sync-scripts"; chmod +x "$PLUG/skills/queue/sync-scripts"
  TOOL="$PLUG/skills/sprint/preflight"
}
REAL_TOOL="$TOOL"
fixture
consumer_backlog
scratch_plugin 'echo "FINDING scripts MARKER args=[$*]"; echo OK'
run --repair
check "0276 AC8 the stub's marker is relayed" 'has "FINDING scripts MARKER"'
check "0276 AC8 it is the only scripts finding" '[ "$(printf "%s\n" "$OUT" | grep -c "^FINDING scripts ")" -eq 1 ]'
scratch_plugin 'echo "FINDING scripts MARKER args=[$*]"; echo "REPAIR re-copy x"; [ "${1:-}" != --apply ] || echo "APPLIED MARKER"'
run
check "0276 AC8 without --repair, --apply is never passed" 'has "FINDING scripts MARKER" && ! has "--apply" && ! has "APPLIED"'
run --repair
check "0276 AC8 with --repair, the APPLIED line is the script's own, before the RECHECK" 'printf "%s\n" "$OUT" | sed "/^RECHECK$/q" | grep -qx "APPLIED MARKER"'
scratch_plugin 'echo "no templates here" >&2; exit 2'
run --repair
check "0276 AC8 a sync-scripts that cannot read the state is a finding, not silence" '[ "$RC" -eq 0 ] && printf "%s\n" "$OUT" | grep "^FINDING scripts " | grep -q "no templates here" && after scripts | grep -q "^ASK "'
TOOL="$REAL_TOOL"

echo "retro 2026-12-27 — the tools checkout is fetched, and one behind its remote is said to hold an old buffer"
fixture
TO="$O"; TC="$C"
fixture
mkdir -p "$C/.tickets"
printf 'project: x\ntools:\n  repo: https://example.invalid/t\n  path: %s\n' "$TC" > "$C/.tickets/config.yml"
git -C "$C" add -A; git -C "$C" commit -qm config; git -C "$C" push -q origin main
run
check "tools: level with its remote is OK" '[ "$(after tools-checkout)" = OK ]'
git clone -q "$TO" "$WORK/tpush"; printf 'n\n' > "$WORK/tpush/n.txt"
git -C "$WORK/tpush" add n.txt; git -C "$WORK/tpush" commit -qm later; git -C "$WORK/tpush" push -q origin main
TB="$(git -C "$TC" rev-parse HEAD)"
run --repair
check "tools: exits 0" '[ "$RC" -eq 0 ]'
check "tools: names the checkout and the count" 'has "FINDING tools-checkout $TC is behind its remote by 1 commit(s)"'
check "tools: the remedy is an ASK naming that checkout" '[ "$(after tools-checkout)" = "ASK git -C $TC merge --ff-only '"'"'@{u}'"'"', or read the remote'"'"'s buffer; never repaired here" ]'
check "tools: --repair leaves that checkout where it was" '[ "$(git -C "$TC" rev-parse HEAD)" = "$TB" ]'
git -C "$TC" remote set-url origin "$WORK/gone.git"
run
check "tools: a fetch that fails is a finding, never OK" 'has "FINDING tools-checkout git fetch in $TC failed" && [ "$(after tools-checkout)" != OK ]'
printf 'project: x\ntools:\n  path: .\n' > "$C/.tickets/config.yml"
run
check "tools: a path naming this repo itself prints no tools line" '! has "FINDING tools-checkout"'

echo "FR1 — usage and a non-checkout are the only non-zero exits"
OUT="$("$TOOL" --bogus 2>&1)" && RC=0 || RC=$?
check "FR1 bad usage exits non-zero" '[ "$RC" -ne 0 ]'
mkdir -p "$WORK/plain"
OUT="$(cd "$WORK/plain" && "$TOOL" 2>&1)" && RC=0 || RC=$?
check "FR1 outside a git checkout exits non-zero" '[ "$RC" -ne 0 ]'

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" -eq 0 ]
